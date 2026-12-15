import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:student_performance_portal/features/admin/application/admin_report_export.dart';
import 'package:student_performance_portal/features/auth/domain/portal_user.dart';

void main() {
  test('CSV export escapes commas in names', () {
    final csv = AdminReportExport.toCsv(
      users: [
        const AppUser(
          id: 'student-1',
          email: 'student@school.edu',
          displayName: 'Family, Student',
          role: UserRole.student,
        ),
      ],
      classes: const [],
      grades: const [],
      attendance: const [],
    );

    expect(csv, contains('"Family, Student"'));
  });

  test('PDF export returns a PDF document', () async {
    final pdf = await AdminReportExport.toPdf(
      users: const [],
      classes: const [],
      grades: const [],
      attendance: const [],
    );

    expect(utf8.decode(pdf.take(4).toList()), '%PDF');
  });
}
