import 'package:flutter_test/flutter_test.dart';
import 'package:student_performance_portal/features/home/application/smart_insights.dart';
import 'package:student_performance_portal/features/school/domain/school_models.dart';

void main() {
  test('insights report subject changes across the latest two terms', () {
    final insights = SmartInsights.generate(
      grades: [
        _grade(id: 'old', termId: 'term-1', score: 72),
        _grade(id: 'new', termId: 'term-2', score: 80),
      ],
      attendance: const [],
      terms: [
        _term(id: 'term-1', name: 'Term 1', month: 8),
        _term(id: 'term-2', name: 'Term 2', month: 11),
      ],
      subjects: const [Subject(id: 'math', name: 'Mathematics', code: 'MATH')],
    );

    expect(
      insights.any(
        (insight) =>
            insight.kind == InsightKind.positive &&
            insight.message.contains(
              'Mathematics improved 8.0 percentage points',
            ),
      ),
      isTrue,
    );
  });

  test('insights flag low attendance and ignore excused days', () {
    final insights = SmartInsights.generate(
      grades: const [],
      attendance: [
        _attendance('present', AttendanceStatus.present, DateTime(2026, 12, 1)),
        _attendance('absent-1', AttendanceStatus.absent, DateTime(2026, 12, 2)),
        _attendance('absent-2', AttendanceStatus.absent, DateTime(2026, 12, 3)),
        _attendance('excused', AttendanceStatus.excused, DateTime(2026, 12, 4)),
      ],
      terms: [
        _term(id: 'term-1', name: 'Term 1', month: 8),
        _term(id: 'term-2', name: 'Term 2', month: 11),
      ],
      subjects: const [],
    );

    expect(
      insights.any((insight) => insight.title == 'Attendance is below 80%'),
      isTrue,
    );
  });
}

Grade _grade({
  required String id,
  required String termId,
  required double score,
}) => Grade(
  id: id,
  studentId: 'student-1',
  classId: 'class-1',
  subjectId: 'math',
  termId: termId,
  assessmentType: 'Exam',
  score: score,
  maxScore: 100,
  weight: 1,
  recordedAt: DateTime(2026, 10, 1),
);

Term _term({required String id, required String name, required int month}) =>
    Term(
      id: id,
      name: name,
      startsAt: DateTime(2026, month),
      endsAt: DateTime(2026, month + 1, 0),
    );

AttendanceRecord _attendance(
  String id,
  AttendanceStatus status,
  DateTime date,
) => AttendanceRecord(
  id: id,
  studentId: 'student-1',
  classId: 'class-1',
  date: date,
  status: status,
);
