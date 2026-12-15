const { initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { FieldValue, getFirestore } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");
const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { HttpsError, onCall } = require("firebase-functions/v2/https");

initializeApp();

const roles = new Set(["admin", "teacher", "student", "parent"]);

async function requireAdministrator(request) {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Sign in as a school administrator.");
  }
  const profile = await getFirestore()
      .collection("users")
      .doc(request.auth.uid)
      .get();
  if (profile.data()?.role !== "admin" || profile.data()?.isActive !== true) {
    throw new HttpsError("permission-denied", "Administrator access is required.");
  }
}

function requiredString(value, fieldName) {
  if (typeof value !== "string" || value.trim().length === 0) {
    throw new HttpsError("invalid-argument", `${fieldName} is required.`);
  }
  return value.trim();
}

function validateRole(value) {
  if (!roles.has(value)) {
    throw new HttpsError("invalid-argument", "Choose a valid school role.");
  }
  return value;
}

exports.createSchoolUser = onCall(async (request) => {
  await requireAdministrator(request);
  const email = requiredString(request.data?.email, "Email").toLowerCase();
  const password = requiredString(request.data?.password, "Password");
  const displayName = requiredString(request.data?.displayName, "Display name");
  const role = validateRole(request.data?.role);
  if (password.length < 8) {
    throw new HttpsError("invalid-argument", "Password must be at least 8 characters.");
  }

  const auth = getAuth();
  const user = await auth.createUser({ email, password, displayName });
  try {
    await getFirestore().collection("users").doc(user.uid).set({
      email,
      displayName,
      role,
      isActive: true,
      childIds: [],
      classIds: [],
      createdAt: FieldValue.serverTimestamp(),
    });
  } catch (error) {
    await auth.deleteUser(user.uid);
    throw new HttpsError("internal", "Could not create the school profile.");
  }
  return { uid: user.uid };
});

exports.updateSchoolUserProfile = onCall(async (request) => {
  await requireAdministrator(request);
  const userId = requiredString(request.data?.userId, "User ID");
  const email = requiredString(request.data?.email, "Email").toLowerCase();
  const displayName = requiredString(request.data?.displayName, "Display name");
  const role = validateRole(request.data?.role);
  const childIds = request.data?.childIds;
  const classIds = request.data?.classIds;
  if (!Array.isArray(childIds) || !Array.isArray(classIds)) {
    throw new HttpsError("invalid-argument", "Child and class links must be lists.");
  }
  if (userId === request.auth.uid && role !== "admin") {
    throw new HttpsError("failed-precondition", "You cannot remove your own administrator role.");
  }

  const auth = getAuth();
  const userRef = getFirestore().collection("users").doc(userId);
  const previousAuth = await auth.getUser(userId);
  const previousProfile = await userRef.get();
  if (!previousProfile.exists) {
    throw new HttpsError("not-found", "School profile not found.");
  }
  try {
    await auth.updateUser(userId, { email, displayName });
    await userRef.update({
      email,
      displayName,
      role,
      childIds,
      classIds,
      updatedAt: FieldValue.serverTimestamp(),
    });
  } catch (error) {
    await auth.updateUser(userId, {
      email: previousAuth.email,
      displayName: previousAuth.displayName,
    });
    throw new HttpsError("internal", "Could not update the school profile.");
  }
  return { uid: userId };
});

exports.setSchoolUserActive = onCall(async (request) => {
  await requireAdministrator(request);
  const userId = requiredString(request.data?.userId, "User ID");
  const active = request.data?.active;
  if (typeof active !== "boolean") {
    throw new HttpsError("invalid-argument", "Active status must be true or false.");
  }
  if (userId === request.auth.uid && !active) {
    throw new HttpsError("failed-precondition", "You cannot deactivate your own account.");
  }

  const auth = getAuth();
  const userRef = getFirestore().collection("users").doc(userId);
  const previousAuth = await auth.getUser(userId);
  const previousProfile = await userRef.get();
  if (!previousProfile.exists) {
    throw new HttpsError("not-found", "School profile not found.");
  }
  try {
    await auth.updateUser(userId, { disabled: !active });
    await userRef.update({
      isActive: active,
      updatedAt: FieldValue.serverTimestamp(),
    });
    if (!active) await auth.revokeRefreshTokens(userId);
  } catch (error) {
    if (previousAuth.disabled !== !active) {
      await auth.updateUser(userId, { disabled: previousAuth.disabled });
    }
    throw new HttpsError("internal", "Could not update account status.");
  }
  return { uid: userId, active };
});

async function createAndSendNotification({
  sourceId,
  user,
  title,
  body,
  category,
}) {
  const firestore = getFirestore();
  const notificationRef = firestore
      .collection("notifications")
      .doc(`${sourceId}_${user.id}`);
  let shouldSend = false;
  await firestore.runTransaction(async (transaction) => {
    const notification = await transaction.get(notificationRef);
    if (notification.data()?.pushSent === true) return;
    if (!notification.exists) {
      transaction.create(notificationRef, {
        userId: user.id,
        title,
        body,
        type: category,
        createdAt: FieldValue.serverTimestamp(),
        isRead: false,
        pushSent: false,
      });
    }
    shouldSend = true;
  });
  if (!shouldSend) return;

  const devices = await firestore
      .collection("users")
      .doc(user.id)
      .collection("devices")
      .get();
  const tokens = devices.docs
      .filter((device) => {
        const categories = device.data().notificationCategories;
        return !Array.isArray(categories) || categories.includes(category);
      })
      .map((device) => ({
        id: device.id,
        reference: device.ref,
        token: device.data().installationId,
      }))
      .filter((device) => typeof device.token === "string" && device.token.length > 0);

  for (let start = 0; start < tokens.length; start += 500) {
    const batch = tokens.slice(start, start + 500);
    const response = await getMessaging().sendEachForMulticast({
      tokens: batch.map((device) => device.token),
      notification: { title, body },
      data: {
        category,
        route: `/dashboard/${user.role}/notifications`,
      },
      android: {
        priority: "high",
        notification: { channelId: "school_updates" },
      },
    });
    const invalidDevices = batch.filter((device, index) => {
      const code = response.responses[index].error?.code;
      return code === "messaging/registration-token-not-registered" ||
        code === "messaging/invalid-registration-token";
    });
    await Promise.all(invalidDevices.map((device) => device.reference.delete()));
  }
  await notificationRef.update({
    pushSent: true,
    pushSentAt: FieldValue.serverTimestamp(),
  });
}

async function activeUsersForRoles(targetRoles) {
  const roleIds = [...new Set(targetRoles)].filter((role) => roles.has(role));
  const snapshots = await Promise.all(roleIds.map((role) =>
    getFirestore()
        .collection("users")
        .where("role", "==", role)
        .where("isActive", "==", true)
        .get()));
  const usersById = new Map();
  for (const snapshot of snapshots) {
    for (const document of snapshot.docs) {
      usersById.set(document.id, { id: document.id, ...document.data() });
    }
  }
  return [...usersById.values()];
}

exports.notifyAnnouncementRecipients = onDocumentCreated(
    "announcements/{announcementId}",
    async (event) => {
      const announcement = event.data?.data();
      if (!announcement) return;
      const targetRoles = Array.isArray(announcement.roles)
        ? announcement.roles
        : [];
      const targetClasses = Array.isArray(announcement.classIds)
        ? announcement.classIds
        : [];
      const recipients = await activeUsersForRoles(targetRoles);
      await Promise.all(recipients
          .filter((user) => targetClasses.length === 0 ||
            targetClasses.some((classId) =>
              Array.isArray(user.classIds) && user.classIds.includes(classId)))
          .map((user) => createAndSendNotification({
            sourceId: `announcement_${event.params.announcementId}`,
            user,
            title: announcement.title || "School announcement",
            body: announcement.body || "A new school announcement is available.",
            category: "announcements",
          })));
    },
);

async function studentAndParentRecipients(studentId) {
  const firestore = getFirestore();
  const [student, parents] = await Promise.all([
    firestore.collection("users").doc(studentId).get(),
    firestore.collection("users")
        .where("role", "==", "parent")
        .where("isActive", "==", true)
        .where("childIds", "array-contains", studentId)
        .get(),
  ]);
  const recipients = [];
  if (student.exists && student.data()?.isActive === true) {
    recipients.push({ id: student.id, ...student.data() });
  }
  for (const parent of parents.docs) {
    recipients.push({ id: parent.id, ...parent.data() });
  }
  return recipients;
}

exports.notifyOnGradeAdded = onDocumentCreated("grades/{gradeId}", async (event) => {
  const grade = event.data?.data();
  if (!grade?.studentId) return;
  const recipients = await studentAndParentRecipients(grade.studentId);
  const subject = typeof grade.subjectId === "string" ? grade.subjectId : "class";
  const assessment = typeof grade.assessmentType === "string"
    ? grade.assessmentType.toLowerCase()
    : "assessment";
  await Promise.all(recipients.map((user) => createAndSendNotification({
    sourceId: `grade_${event.params.gradeId}`,
    user,
    title: "A new grade is available",
    body: `A ${assessment} grade was posted for ${subject}.`,
    category: "grades",
  })));
});

exports.notifyOnAbsence = onDocumentCreated(
    "attendance/{recordId}",
    async (event) => {
      const record = event.data?.data();
      if (record?.status !== "absent" || !record.studentId) return;
      const recipients = await studentAndParentRecipients(record.studentId);
      await Promise.all(recipients.map((user) => createAndSendNotification({
        sourceId: `absence_${event.params.recordId}`,
        user,
        title: "Attendance alert",
        body: "An absence has been recorded. Contact the school if you need help.",
        category: "attendance",
      })));
    },
);
