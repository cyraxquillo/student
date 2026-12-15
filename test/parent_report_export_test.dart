import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:student_performance_portal/features/auth/domain/portal_user.dart';
import 'package:student_performance_portal/features/parent/application/parent_report_export.dart';
import 'package:student_performance_portal/features/school/domain/school_models.dart';

void main() {
  test('parent report export creates a PDF report card', () async {
    final pdf = await ParentReportExport.toPdf(
      child: const AppUser(
        id: 'student-1',
        email: 'student@school.edu',
        displayName: 'Alex Student',
        role: UserRole.student,
      ),
      terms: [
        Term(
          id: 'term-1',
          name: 'Term 1',
          startsAt: DateTime(2026, 8, 24),
          endsAt: DateTime(2026, 12, 18),
        ),
      ],
      subjects: const [Subject(id: 'math', name: 'Mathematics', code: 'MATH')],
      grades: [
        Grade(
          id: 'grade-1',
          studentId: 'student-1',
          classId: 'class-1',
          subjectId: 'math',
          termId: 'term-1',
          assessmentType: 'Quiz',
          score: 92,
          maxScore: 100,
          weight: 1,
          recordedAt: DateTime(2026, 10, 1),
        ),
      ],
      attendance: [
        AttendanceRecord(
          id: 'attendance-1',
          studentId: 'student-1',
          classId: 'class-1',
          date: DateTime(2026, 12, 1),
          status: AttendanceStatus.present,
        ),
      ],
      remarks: const [],
    );

    expect(utf8.decode(pdf.take(4).toList()), '%PDF');
  });
}
