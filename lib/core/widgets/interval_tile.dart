import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../i18n/i18n.dart';
import '../units/interval.dart';

/// A setting for "every N seconds": quick choices, or any number typed in.
class IntervalTile extends StatelessWidget {
  const IntervalTile({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.presets,
    required this.onChanged,
    this.info,
    this.warnAbove,
    this.warning,
  });

  final IconData icon;
  final String title;
  final int value;
  final List<int> presets;
  final ValueChanged<int> onChanged;

  /// Explanation inside the dialog.
  final String? info;

  /// [warning] is shown for values above [warnAbove]; they can still be saved.
  final int? warnAbove;
  final String? warning;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon),
        title: Text(context.tr(title)),
        subtitle: Text(formatInterval(value)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          final v = await showDialog<int>(context: context, builder: (_) => _IntervalDialog(this));
          if (v != null && v != value) onChanged(v);
        },
      );
}

class _IntervalDialog extends StatefulWidget {
  const _IntervalDialog(this.tile);
  final IntervalTile tile;

  @override
  State<_IntervalDialog> createState() => _IntervalDialogState();
}

class _IntervalDialogState extends State<_IntervalDialog> {
  late final _text = TextEditingController(text: '${widget.tile.value}');

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tile;
    final sec = parseInterval(_text.text);
    final warn = t.warnAbove != null && sec != null && sec > t.warnAbove!;
    return AlertDialog(
      title: Text(context.tr(t.title)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (t.info != null) ...[Text(t.info!), const SizedBox(height: 12)],
            Wrap(
              spacing: 8,
              children: [
                for (final p in t.presets)
                  ChoiceChip(
                    label: Text('$p s'),
                    showCheckmark: false,
                    selected: sec == p,
                    onSelected: (_) => setState(() => _text.text = '$p'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _text,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: context.tr('Seconds'),
                helperText: 'Any number from $kMinIntervalSec to $kMaxIntervalSec',
                errorText:
                    sec == null ? 'Enter a number from $kMinIntervalSec to $kMaxIntervalSec' : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
            if (warn && t.warning != null) ...[
              const SizedBox(height: 12),
              Text(t.warning!, style: const TextStyle(color: Colors.amber)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Cancel'))),
        TextButton(
          onPressed: sec == null ? null : () => Navigator.pop(context, sec),
          child: Text(context.tr('Save')),
        ),
      ],
    );
  }
}
