import 'package:flutter_test/flutter_test.dart';
import 'package:student_performance_portal/features/school/domain/grade_calculator.dart';
import 'package:student_performance_portal/features/school/domain/school_models.dart';

void main() {
  test('weighted average normalizes assessment weights', () {
    final average = GradeCalculator.weightedAverage([
      _grade('quiz', score: 80, weight: .25),
      _grade('exam', score: 90, weight: .75),
    ]);

    expect(average, 87.5);
  });

  test('weighted average is null when there are no grades', () {
    expect(GradeCalculator.weightedAverage(const []), isNull);
  });

  test('GPA uses the documented 4.0 thresholds', () {
    expect(GradeCalculator.gpaForPercentage(90), 4);
    expect(GradeCalculator.gpaForPercentage(80), 3);
    expect(GradeCalculator.gpaForPercentage(70), 2);
    expect(GradeCalculator.gpaForPercentage(60), 1);
    expect(GradeCalculator.gpaForPercentage(59.9), 0);
  });

  test('grade validation rejects scores beyond the maximum', () {
    expect(
      () => GradeCalculator.validate(score: 101, maxScore: 100, weight: 1),
      throwsFormatException,
    );
  });
}

Grade _grade(String id, {required double score, required double weight}) =>
    Grade(
      id: id,
      studentId: 'student-1',
      classId: 'class-1',
      subjectId: 'math',
      termId: 'term-1',
      assessmentType: id,
      score: score,
      maxScore: 100,
      weight: weight,
      recordedAt: DateTime(2026, 12, 14),
    );
