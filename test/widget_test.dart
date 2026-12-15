import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:student_performance_portal/app.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('valid preview sign-in opens the role dashboard', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: StudentPerformancePortalApp()),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'alex.student@school.edu',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'preview-password',
    );
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Good day, Alex Student'), findsOneWidget);
    expect(find.text('Student · Today at a glance'), findsOneWidget);
    expect(find.text('90.5%'), findsOneWidget);
  });

  testWidgets('signed-in users are redirected from another role dashboard', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: StudentPerformancePortalApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use demo account'));
    await tester.pumpAndSettle();

    final router = GoRouter.of(
      tester.element(find.text('Good day, Alex Student')),
    );
    router.go('/dashboard/admin');
    await tester.pumpAndSettle();

    expect(find.text('Good day, Alex Student'), findsOneWidget);
    expect(find.text('Grades'), findsOneWidget);
    expect(find.text('People'), findsNothing);
  });

  testWidgets('invalid email is rejected before sign-in', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: StudentPerformancePortalApp()),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'not-an-email');
    await tester.enterText(find.byType(TextFormField).at(1), 'password');
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('signed-in role is loaded from the demo profile', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: StudentPerformancePortalApp()),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'linda.parent@school.edu',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'preview-password',
    );
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Good day, Linda Park'), findsOneWidget);
    expect(find.text('Parent / Guardian · Today at a glance'), findsOneWidget);
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('teacher can open class tools from the class roster', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: StudentPerformancePortalApp()),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'maya.teacher@school.edu',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'preview-password',
    );
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Classes'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('My classes'), findsOneWidget);
    await tester.tap(find.text('Grade 8 — A'));
    await tester.pumpAndSettle();
    expect(find.text('Gradebook'), findsOneWidget);

    await tester.tap(find.byTooltip('Enter grade for Alex Student'));
    await tester.pumpAndSettle();
    expect(find.text('Enter grade - Alex Student'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), '105');
    await tester.enterText(find.byType(TextFormField).at(1), '100');
    await tester.enterText(find.byType(TextFormField).at(2), '50');
    await tester.tap(find.text('Save grade'));
    await tester.pumpAndSettle();
    expect(find.text('Score cannot exceed the maximum.'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Enter grade for Alex Student'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '95');
    await tester.enterText(find.byType(TextFormField).at(1), '100');
    await tester.enterText(find.byType(TextFormField).at(2), '50');
    await tester.tap(find.text('Save grade'));
    await tester.pumpAndSettle();
    expect(find.text('Enter grade - Alex Student'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(
      find.descendant(
        of: find.byType(TabBar),
        matching: find.text('Attendance'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Daily attendance'), findsOneWidget);
    await tester.tap(find.text('Mark all present'));
    await tester.tap(find.text('Save attendance'));
    await tester.pumpAndSettle();
    expect(find.text('Attendance saved.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    final remarksTab = find.descendant(
      of: find.byType(TabBar),
      matching: find.text('Remarks'),
    );
    await tester.ensureVisible(remarksTab);
    await tester.tap(remarksTab);
    await tester.pumpAndSettle();
    expect(find.text('Student remarks'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('teacherRemarkContent')),
      'Shows persistence when explaining problem-solving steps.',
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('teacherRemarkContent')))
          .controller!
          .text,
      'Shows persistence when explaining problem-solving steps.',
    );
    final saveRemarkButton = find.text('Save remark');
    await tester.ensureVisible(saveRemarkButton);
    await tester.tap(saveRemarkButton);
    await tester.pumpAndSettle();
    expect(find.text('Choose a student.'), findsNothing);
    expect(find.text('Enter a remark before saving.'), findsNothing);
    expect(find.text('Your teacher session has expired.'), findsNothing);
    expect(find.text('Remark saved.'), findsOneWidget);
    expect(find.textContaining('Could not save remark:'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    final performanceTab = find.descendant(
      of: find.byType(TabBar),
      matching: find.text('Performance'),
    );
    await tester.ensureVisible(performanceTab);
    await tester.tap(performanceTab);
    await tester.pumpAndSettle();
    expect(find.text('Class performance'), findsOneWidget);
    final announcementsTab = find.descendant(
      of: find.byType(TabBar),
      matching: find.text('Announcements'),
    );
    await tester.ensureVisible(announcementsTab);
    await tester.tap(announcementsTab);
    await tester.pumpAndSettle();
    expect(find.text('Class announcement'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('teacherAnnouncementTitle')),
      'Upcoming quiz',
    );
    await tester.enterText(
      find.byKey(const Key('teacherAnnouncementBody')),
      "Please review this week's class notes.",
    );
    final sendAnnouncementButton = find.text('Send to this class');
    await tester.ensureVisible(sendAnnouncementButton);
    await tester.tap(sendAnnouncementButton);
    await tester.pumpAndSettle();
    expect(find.text('Announcement sent to this class.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('student can review records and add a learning goal', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: StudentPerformancePortalApp()),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'alex.student@school.edu',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'preview-password',
    );
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Grades'));
    await tester.pumpAndSettle();
    expect(find.text('My grades'), findsOneWidget);
    expect(find.text('Term 2 average'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Performance trends'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Performance trends'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byTooltip('Add goal'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip('Add goal'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Improve my attendance',
    );
    await tester.enterText(find.byType(TextFormField).at(1), '98');
    await tester.tap(find.text('Add goal'));
    await tester.pumpAndSettle();
    expect(find.text('Goal added.'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Attendance'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('My attendance'), findsOneWidget);
    expect(find.text('Attendance rate'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Schedule'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Class schedule'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Mathematics unit assessment'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Mathematics unit assessment'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Science lab report due'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Science lab report due'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Updates'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Announcements and remarks'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Term assessments'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Term assessments'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('parent can view a child report and school updates', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: StudentPerformancePortalApp()),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'taylor.parent@school.edu',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'preview-password',
    );
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Children'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Child progress'), findsOneWidget);
    expect(find.text('Alex Student'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Olivia Park').last);
    await tester.pumpAndSettle();
    expect(
      find.text('Following Olivia Park’s school progress'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Grades by term'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Grades by term'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Share / print report card (PDF)'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Share / print report card (PDF)'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Attendance'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Attendance history'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Updates'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Announcements and remarks'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Term assessments'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.scrollUntilVisible(
      find.text('Olivia has shown great consistency with her assignments.'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Olivia has shown great consistency with her assignments.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('administrator can open and search school users', (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: StudentPerformancePortalApp()),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'admin@school.edu',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'preview-password',
    );
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.people_outline_rounded));
    await tester.pumpAndSettle();
    expect(
      find.text('Manage accounts, roles, and parent-child links'),
      findsOneWidget,
    );
    expect(find.text('Maya Chen'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Maya Chen');
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Text && widget.data == 'Maya Chen',
      ),
      findsOneWidget,
    );
    expect(find.text('alex.student@school.edu'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.byIcon(Icons.class_outlined),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Classes and curriculum'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.byIcon(Icons.insights_outlined),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('School insights'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.byIcon(Icons.campaign_outlined),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Post an announcement'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.byIcon(Icons.assessment_outlined),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('School reports'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('admin phone navigation keeps reports reachable', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: StudentPerformancePortalApp()),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'admin@school.edu',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'preview-password',
    );
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    await tester.tap(find.text('Insights'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('School reports'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile navigation opens role pages and settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: StudentPerformancePortalApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use demo account'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Grades'), findsOneWidget);
    await tester.tap(find.text('Grades'));
    await tester.pumpAndSettle();
    expect(find.text('My grades'), findsOneWidget);

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Your profile'), findsOneWidget);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('settings.themeMode'), 'dark');
    expect(preferences.getBool('settings.notificationsEnabled'), isTrue);
  });
}
