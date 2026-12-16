import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../nutrition_state.dart';
import '../quick_log_parser.dart';
import 'food_picker.dart';
import 'food_rating_chip.dart';

/// Type or say what you ate ("2 roti and dal, 1 katori rice, chai") and add it
/// to a meal in one tap.
class QuickLogScreen extends ConsumerStatefulWidget {
  const QuickLogScreen({super.key, required this.meal, required this.day});
  final MealType meal;
  final DateTime day;

  @override
  ConsumerState<QuickLogScreen> createState() => _QuickLogScreenState();
}

class _QuickLogScreenState extends ConsumerState<QuickLogScreen> {
  final _text = TextEditingController();
  late MealType _meal = widget.meal;
  List<QuickLogItem> _items = const [];

  SpeechToText? _speech;
  bool _listening = false;
  String _baseText = '';

  @override
  void dispose() {
    _speech?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _reparse() {
    final foods = ref.read(allFoodsProvider);
    setState(() => _items = parseQuickLog(_text.text, foods));
  }

  Future<void> _toggleMic() async {
    if (_listening) {
      await _speech?.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    try {
      final speech = _speech ??= SpeechToText();
      final ok = await speech.initialize(
        onError: (e) {
          if (mounted) setState(() => _listening = false);
        },
        onStatus: (s) {
          if ((s == 'done' || s == 'notListening') && mounted) {
            setState(() => _listening = false);
          }
        },
      );
      if (!ok) {
        if (mounted) {
          toast(context,
              'Voice input is not available. Check the microphone permission and that speech recognition is installed.');
        }
        return;
      }
      String? localeId;
      try {
        final locales = await speech.locales();
        for (final l in locales) {
          final id = l.localeId.replaceAll('-', '_').toLowerCase();
          if (id == 'en_in') localeId = l.localeId;
        }
      } catch (_) {}
      _baseText = _text.text.trim();
      setState(() => _listening = true);
      await speech.listen(
        onResult: (r) {
          final spoken = r.recognizedWords;
          _text.text = _baseText.isEmpty ? spoken : '$_baseText, $spoken';
          _text.selection = TextSelection.collapsed(offset: _text.text.length);
          _reparse();
        },
        listenOptions: SpeechListenOptions(
          localeId: localeId,
          partialResults: true,
          cancelOnError: true,
          listenFor: const Duration(seconds: 40),
          pauseFor: const Duration(seconds: 4),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _listening = false);
        toast(context, 'Voice input is not available on this device.');
      }
    }
  }

  void _setQty(int i, double q) {
    if (q < 0.25) return;
    setState(() => _items = [
          for (var k = 0; k < _items.length; k++) k == i ? _items[k].copyWith(qty: q) : _items[k]
        ]);
  }

  Future<void> _change(int i) async {
    final food = await pickFood(context, ref.read(allFoodsProvider),
        title: 'Choose food for "${_items[i].text}"');
    if (food == null) return;
    setState(() => _items = [
          for (var k = 0; k < _items.length; k++) k == i ? _items[k].copyWith(food: food) : _items[k]
        ]);
  }

  Future<void> _addAll() async {
    final log = ref.read(foodLogProvider.notifier);
    var n = 0;
    for (final it in _items) {
      final f = it.food;
      if (f == null) continue;
      await log.add(FoodEntry.fromFood(food: f, date: widget.day, meal: _meal, qty: it.qty));
      n++;
    }
    if (!mounted) return;
    Navigator.pop(context, n);
    toast(context, '$n item(s) added to ${_meal.label}');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final matched = _items.where((e) => e.food != null).toList();
    final kcal = matched.fold<double>(0, (s, e) => s + e.food!.kcal * e.qty);

    return Scaffold(
      appBar: AppBar(title: const Text('Quick log')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          SegmentedButton<MealType>(
            showSelectedIcon: false,
            segments: [
              for (final m in MealType.values) ButtonSegment(value: m, label: Text(m.label)),
            ],
            selected: {_meal},
            onSelectionChanged: (s) => setState(() => _meal = s.first),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _text,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.none,
            onChanged: (_) => _reparse(),
            decoration: InputDecoration(
              hintText: 'e.g. 2 roti and dal, 1 katori rice, chai',
              helperText: 'Separate foods with commas or "and". Say or type quantities.',
              suffixIcon: IconButton(
                tooltip: _listening ? 'Stop listening' : 'Speak',
                icon: Icon(_listening ? Icons.mic : Icons.mic_none,
                    color: _listening ? Colors.redAccent : AppColors.emerald),
                onPressed: _toggleMic,
              ),
            ),
          ),
          if (_listening)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Listening...', style: text.bodySmall?.copyWith(color: Colors.redAccent)),
            ),
          const SizedBox(height: 8),
          if (_items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text('What you type or say appears here as food rows you can edit.',
                  textAlign: TextAlign.center, style: text.bodySmall),
            ),
          for (var i = 0; i < _items.length; i++) _row(context, i),
          if (matched.isNotEmpty) ...[
            const SizedBox(height: 8),
            Center(
              child: Text('${matched.length} item(s)  -  ${kcal.round()} kcal',
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _addAll,
              icon: const Icon(Icons.playlist_add_check),
              label: Text('Add ${matched.length} to ${_meal.label}'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(BuildContext context, int i) {
    final it = _items[i];
    final f = it.food;
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(f?.name ?? 'No match for "${it.text}"',
                      style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: f == null ? Colors.redAccent : null)),
                ),
                if (f != null) FoodRatingChip(food: f),
                IconButton(
                  tooltip: 'Remove',
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => setState(() => _items = [
                        for (var k = 0; k < _items.length; k++)
                          if (k != i) _items[k]
                      ]),
                ),
              ],
            ),
            if (f != null)
              Text('1 serving = ${f.serving}   -   heard "${it.text}"', style: text.bodySmall),
            const SizedBox(height: 4),
            Row(
              children: [
                if (f != null) ...[
                  IconButton.filledTonal(
                    visualDensity: VisualDensity.compact,
                    onPressed: it.qty > 0.25 ? () => _setQty(i, it.qty - 0.5 < 0.25 ? 0.25 : it.qty - 0.5) : null,
                    icon: const Icon(Icons.remove),
                  ),
                  SizedBox(
                    width: 64,
                    child: Text(_fmt(it.qty),
                        textAlign: TextAlign.center,
                        style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  ),
                  IconButton.filledTonal(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _setQty(i, it.qty + 0.5),
                    icon: const Icon(Icons.add),
                  ),
                  const SizedBox(width: 10),
                  Text('${(f.kcal * it.qty).round()} kcal',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
                const Spacer(),
                TextButton.icon(
                  onPressed: () => _change(i),
                  icon: const Icon(Icons.swap_horiz, size: 18),
                  label: Text(f == null ? 'Choose food' : 'Change'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _fmt(double q) => q == q.roundToDouble() ? q.toInt().toString() : q.toString();
