import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/storage.dart';
import '../journal_state.dart';
import '../nutrition_state.dart';
import '../../../core/i18n/i18n.dart';

class _Mood {
  const _Mood(this.icon, this.label, this.color);
  final IconData icon;
  final String label;
  final Color color;
}

const _moods = <_Mood>[
  _Mood(Icons.sentiment_very_dissatisfied, 'Awful', Color(0xFFE5484D)),
  _Mood(Icons.sentiment_dissatisfied, 'Not great', Color(0xFFF08A24)),
  _Mood(Icons.sentiment_neutral, 'Okay', Color(0xFFE5B800)),
  _Mood(Icons.sentiment_satisfied, 'Good', Color(0xFF4CBF7A)),
  _Mood(Icons.sentiment_very_satisfied, 'Great', Color(0xFF10DC96)),
];

/// Small row under a meal: the saved note and mood, or a prompt to add one.
class MealJournalRow extends ConsumerWidget {
  const MealJournalRow({super.key, required this.day, required this.meal});
  final DateTime day;
  final MealType meal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entry = ref.watch(journalForMealProvider(journalKey(dayKey(day), meal)));
    final text = Theme.of(context).textTheme;
    final mood = entry != null && entry.mood > 0 ? _moods[entry.mood - 1] : null;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => showDialog<void>(
        context: context,
        builder: (_) => _JournalDialog(day: day, meal: meal, initial: entry),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 2),
        child: Row(
          children: [
            Icon(mood?.icon ?? Icons.edit_note_outlined,
                size: 20, color: mood?.color ?? Theme.of(context).hintColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                entry == null || entry.isEmpty
                    ? 'Add a note or how you felt'
                    : (entry.note.isEmpty ? mood!.label : entry.note),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall,
              ),
            ),
            const Icon(Icons.chevron_right, size: 18),
          ],
        ),
      ),
    );
  }
}

class _JournalDialog extends ConsumerStatefulWidget {
  const _JournalDialog({required this.day, required this.meal, this.initial});
  final DateTime day;
  final MealType meal;
  final JournalEntry? initial;

  @override
  ConsumerState<_JournalDialog> createState() => _JournalDialogState();
}

class _JournalDialogState extends ConsumerState<_JournalDialog> {
  late final _note = TextEditingController(text: widget.initial?.note ?? '');
  late int _mood = widget.initial?.mood ?? 0;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('${widget.meal.label} journal'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < _moods.length; i++)
                    Tooltip(
                      message: _moods[i].label,
                      child: IconButton(
                        isSelected: _mood == i + 1,
                        iconSize: 30,
                        icon: Icon(_moods[i].icon,
                            color: _mood == i + 1 ? _moods[i].color : Theme.of(context).hintColor),
                        onPressed: () => setState(() => _mood = _mood == i + 1 ? 0 : i + 1),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _note,
                maxLines: 4,
                minLines: 2,
                maxLength: 300,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'How was this meal? Hunger, cravings, where you ate...',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Cancel'))),
          if (widget.initial != null)
            TextButton(
              onPressed: () async {
                await ref
                    .read(mealJournalProvider.notifier)
                    .save(widget.day, widget.meal, note: '', mood: 0);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Clear'),
            ),
          TextButton(
            onPressed: () async {
              await ref
                  .read(mealJournalProvider.notifier)
                  .save(widget.day, widget.meal, note: _note.text, mood: _mood);
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(context.tr('Save')),
          ),
        ],
      );
}
