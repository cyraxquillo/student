import 'package:flutter_test/flutter_test.dart';
import 'package:student_performance_portal/features/auth/domain/portal_user.dart';
import 'package:student_performance_portal/features/parent/application/parent_providers.dart';
import 'package:student_performance_portal/features/school/domain/school_models.dart';

void main() {
  test('parent alerts include low grades and recorded absences', () {
    final progress = ParentChildProgress(
      child: const AppUser(
        id: 'student-1',
        email: 'student@school.edu',
        displayName: 'Alex Student',
        role: UserRole.student,
      ),
      classes: const [],
      subjects: const [Subject(id: 'math', name: 'Mathematics', code: 'MATH')],
      terms: [
        Term(
          id: 'term-1',
          name: 'Term 1',
          startsAt: DateTime(2026, 8, 24),
          endsAt: DateTime(2026, 12, 18),
        ),
      ],
      grades: [
        Grade(
          id: 'grade-1',
          studentId: 'student-1',
          classId: 'class-1',
          subjectId: 'math',
          termId: 'term-1',
          assessmentType: 'Exam',
          score: 55,
          maxScore: 100,
          weight: 1,
          recordedAt: DateTime(2026, 12, 1),
        ),
      ],
      attendance: [
        AttendanceRecord(
          id: 'present-1',
          studentId: 'student-1',
          classId: 'class-1',
          date: DateTime(2026, 12, 1),
          status: AttendanceStatus.present,
        ),
        AttendanceRecord(
          id: 'late-1',
          studentId: 'student-1',
          classId: 'class-1',
          date: DateTime(2026, 12, 2),
          status: AttendanceStatus.late,
        ),
        AttendanceRecord(
          id: 'absent-1',
          studentId: 'student-1',
          classId: 'class-1',
          date: DateTime(2026, 12, 3),
          status: AttendanceStatus.absent,
        ),
        AttendanceRecord(
          id: 'excused-1',
          studentId: 'student-1',
          classId: 'class-1',
          date: DateTime(2026, 12, 4),
          status: AttendanceStatus.excused,
        ),
      ],
      remarks: const [],
      announcements: const [],
    );

    expect(progress.attendanceRate, 2 / 3);
    expect(
      progress.alerts.map((alert) => alert.title),
      containsAll([
        'Low term average',
        'Low grade in Mathematics',
        '1 recorded absence',
      ]),
    );
  });
}
