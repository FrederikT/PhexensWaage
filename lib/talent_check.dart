import 'dart:math';

int appraisalBonus(int remainingPoints) => max(0, remainingPoints) ~/ 3;

typedef TalentResult = ({
  bool success,
  int remaining,
  int adjustedTalent,
  int pointsSpent,
  bool automatic,
});

TalentResult talentCheck({
  required (int, int, int) attributes,
  required (int, int, int) dice,
  required int talent,
  required int modifier,
}) {
  final adjusted = talent - modifier;
  final (first, second, third) = dice;
  final rolls = [first, second, third];
  final ones = rolls.where((roll) => roll == 1).length;
  final twenties = rolls.where((roll) => roll == 20).length;
  final penalty = max<int>(0, -adjusted);
  final spent =
      max<int>(0, first + penalty - attributes.$1) +
      max<int>(0, second + penalty - attributes.$2) +
      max<int>(0, third + penalty - attributes.$3);
  final pool = max<int>(0, adjusted);
  final success = ones >= 2 || (twenties < 2 && spent <= pool);
  return (
    success: success,
    remaining: !success
        ? 0
        : ones >= 2
        ? pool
        : max(1, pool - spent),
    adjustedTalent: adjusted,
    pointsSpent: spent,
    automatic: ones >= 2 || twenties >= 2,
  );
}
