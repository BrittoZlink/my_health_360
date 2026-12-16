import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../data/indian_foods.dart';
import '../health_score.dart';

Color ratingColor(FoodRating r) => switch (r) {
      FoodRating.healthy => AppColors.emerald,
      FoodRating.okay => Colors.amber,
      FoodRating.limit => Colors.redAccent,
    };

/// Coloured "Healthy / Okay / Limit" chip for one serving of [food].
class FoodRatingChip extends StatelessWidget {
  const FoodRatingChip({super.key, required this.food});
  final FoodItem food;

  @override
  Widget build(BuildContext context) {
    final r = rateFood(food);
    final c = ratingColor(r.rating);
    return Tooltip(
      message: r.reason,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(r.rating.label,
            style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

/// Round score badge (0-10) with its label colour.
class ScoreBadge extends StatelessWidget {
  const ScoreBadge({super.key, required this.result, this.large = false});
  final ScoreResult result;
  final bool large;

  static Color colorFor(double s) {
    if (s >= 8) return AppColors.emerald;
    if (s >= 6.5) return AppColors.cyan;
    if (s >= 4) return Colors.amber;
    return Colors.redAccent;
  }

  @override
  Widget build(BuildContext context) {
    final c = colorFor(result.score);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: large ? 12 : 8, vertical: large ? 6 : 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(result.score.toStringAsFixed(1),
          style: TextStyle(
              color: c, fontWeight: FontWeight.w800, fontSize: large ? 18 : 13)),
    );
  }
}
