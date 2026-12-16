import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../activity_state.dart';
import '../../../core/i18n/i18n.dart';

/// Searchable activity list (150+ built-in and the user's own). Returns the
/// chosen activity, or null when closed.
Future<WorkoutType?> pickWorkoutType(BuildContext context, {String? selectedId}) =>
    showModalBottomSheet<WorkoutType>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ActivityPicker(selectedId: selectedId),
    );

class _ActivityPicker extends ConsumerStatefulWidget {
  const _ActivityPicker({this.selectedId});
  final String? selectedId;

  @override
  ConsumerState<_ActivityPicker> createState() => _ActivityPickerState();
}

class _ActivityPickerState extends ConsumerState<_ActivityPicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(allWorkoutTypesProvider);
    final q = _q.trim().toLowerCase();
    final shown = q.isEmpty
        ? all
        : all
            .where((t) => t.name.toLowerCase().contains(q) || t.group.toLowerCase().contains(q))
            .toList();
    final groups = workoutGroups(shown);
    final text = Theme.of(context).textTheme;

    final rows = <Widget>[];
    for (final g in groups) {
      rows.add(Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
        child: Text(g, style: text.labelLarge?.copyWith(color: AppColors.emerald)),
      ));
      for (final t in shown.where((t) => t.group == g)) {
        final custom = t.group == kCustomGroup;
        rows.add(ListTile(
          dense: true,
          selected: t.id == widget.selectedId,
          title: Text(t.name),
          subtitle: Text('MET ${t.met.toStringAsFixed(1)}'),
          trailing: custom
              ? IconButton(
                  tooltip: context.tr('Delete'),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => ref.read(customActivitiesProvider.notifier).remove(t.id),
                )
              : null,
          onTap: () => Navigator.pop(context, t),
        ));
      }
    }
    if (shown.isEmpty) {
      rows.add(const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text('No activity found. Add your own below.')),
      ));
    }

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.8,
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: TextField(
                  autofocus: false,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search activities',
                  ),
                  onChanged: (v) => setState(() => _q = v),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.add_circle, color: AppColors.emerald),
                title: const Text('Add my own activity'),
                onTap: () async {
                  final t = await _addCustom(context, ref);
                  if (t != null && context.mounted) Navigator.pop(context, t);
                },
              ),
              const Divider(height: 1),
              Expanded(child: ListView(children: rows)),
            ],
          ),
        ),
      ),
    );
  }
}

Future<WorkoutType?> _addCustom(BuildContext context, WidgetRef ref) {
  final name = TextEditingController();
  final met = TextEditingController(text: '4.0');
  final form = GlobalKey<FormState>();
  return showDialog<WorkoutType>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('My activity'),
      content: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Activity name'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: met,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Effort (MET)',
                helperText: 'Light 2-3, moderate 4-6, hard 7-10, very hard 10+',
              ),
              validator: (v) {
                final n = parseNum(v);
                return (n == null || n < 1 || n > 20) ? 'Enter 1 to 20' : null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.tr('Cancel'))),
        TextButton(
          onPressed: () async {
            if (!form.currentState!.validate()) return;
            final t = await ref
                .read(customActivitiesProvider.notifier)
                .add(name: name.text, met: parseNum(met.text)!);
            if (ctx.mounted) Navigator.pop(ctx, t);
          },
          child: Text(context.tr('Save')),
        ),
      ],
    ),
  );
}
