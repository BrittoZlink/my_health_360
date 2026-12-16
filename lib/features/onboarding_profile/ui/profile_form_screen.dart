import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/health/health_calc.dart';
import '../../../core/units/units.dart';
import '../../../core/widgets/widgets.dart';
import '../../shell/home_shell.dart';
import '../profile_state.dart';
import '../../../core/i18n/i18n.dart';

/// Used for first-time setup (isOnboarding) and for editing the profile later.
class ProfileFormScreen extends ConsumerStatefulWidget {
  const ProfileFormScreen({super.key, this.isOnboarding = false});
  final bool isOnboarding;

  @override
  ConsumerState<ProfileFormScreen> createState() => _ProfileFormScreenState();
}

class _ProfileFormScreenState extends ConsumerState<ProfileFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _age;
  late final TextEditingController _height;
  late final TextEditingController _feet;
  late final TextEditingController _inches;
  late final Units _units;
  late final TextEditingController _weight;
  late final TextEditingController _goalWeight;
  Gender _gender = Gender.male;
  ActivityLevel _activity = ActivityLevel.light;
  Goal _goal = Goal.lose;
  DietType _diet = DietType.veg;

  @override
  void initState() {
    super.initState();
    final p = ref.read(profileProvider);
    _name = TextEditingController(text: p?.name ?? '');
    _age = TextEditingController(text: p?.age.toString() ?? '');
    _units = ref.read(unitsProvider);
    _height = TextEditingController(text: p?.heightCm.toStringAsFixed(0) ?? '');
    final ftIn = p == null ? null : cmToFeetInches(p.heightCm);
    _feet = TextEditingController(text: ftIn == null ? '' : '${ftIn.$1}');
    _inches = TextEditingController(text: ftIn == null ? '' : '${ftIn.$2}');
    _weight = TextEditingController(
        text: p == null ? '' : _units.weightValue(p.weightKg).toStringAsFixed(1));
    _goalWeight = TextEditingController(
        text: p == null ? '' : _units.weightValue(p.goalWeightKg).toStringAsFixed(1));
    if (p != null) {
      _gender = p.gender;
      _activity = p.activity;
      _goal = p.goal;
      _diet = p.diet;
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _age, _height, _feet, _inches, _weight, _goalWeight]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _range(String? v, double min, double max, String what) {
    final n = parseNum(v);
    if (n == null) return 'Enter $what';
    if (n < min || n > max) return '$what must be $min-$max';
    return null;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final weight = _units.weightToKg(parseNum(_weight.text)!);
    final goalWeightText = _goalWeight.text.trim();
    final heightCm = _units.height == HeightUnit.cm
        ? parseNum(_height.text)!
        : feetInchesToCm(parseNum(_feet.text)!, parseNum(_inches.text) ?? 0);
    final profile = UserProfile(
      name: _name.text.trim(),
      age: parseNum(_age.text)!.round(),
      gender: _gender,
      heightCm: heightCm,
      weightKg: weight,
      goalWeightKg: goalWeightText.isEmpty ? weight : _units.weightToKg(parseNum(goalWeightText)!),
      activity: _activity,
      goal: _goal,
      diet: _diet,
    );
    await ref.read(profileProvider.notifier).save(profile);
    if (!mounted) return;
    if (widget.isOnboarding) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _TargetsDialog(profile: profile),
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeShell()),
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isOnboarding ? 'Set up your profile' : 'Edit profile'),
        automaticallyImplyLeading: !widget.isOnboarding,
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            if (widget.isOnboarding)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(context.tr('We use this to calculate your daily targets.'), style: t.bodyMedium),
              ),
            SectionTitle(context.tr('About you')),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: context.tr('Name')),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Enter your name' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _age,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: context.tr('Age (years)')),
              validator: (v) => _range(v, 10, 100, 'Age'),
            ),
            const SizedBox(height: 14),
            SegmentedButton<Gender>(
              segments: [
                for (final g in Gender.values) ButtonSegment(value: g, label: Text(g.label)),
              ],
              selected: {_gender},
              onSelectionChanged: (s) => setState(() => _gender = s.first),
            ),
            SectionTitle(context.tr('Body')),
            Row(
              children: [
                if (_units.height == HeightUnit.cm)
                  Expanded(
                    child: TextFormField(
                      controller: _height,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(labelText: context.tr('Height (cm)')),
                      validator: (v) => _range(v, 100, 230, 'Height'),
                    ),
                  )
                else ...[
                  Expanded(
                    child: TextFormField(
                      controller: _feet,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: context.tr('Height (ft)')),
                      validator: (v) => _range(v, 3, 7, 'Feet'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _inches,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(labelText: context.tr('in')),
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? null : _range(v, 0, 11.9, 'Inches'),
                    ),
                  ),
                ],
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _weight,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: 'Weight (${_units.weightLabel})'),
                    validator: (v) => _range(
                        v, _units.weightValue(25).ceilToDouble(), _units.weightValue(250).floorToDouble(), 'Weight'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _goalWeight,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'Goal weight (${_units.weightLabel}, optional)'),
              validator: (v) => (v ?? '').trim().isEmpty
                  ? null
                  : _range(v, _units.weightValue(25).ceilToDouble(),
                      _units.weightValue(250).floorToDouble(), 'Goal weight'),
            ),
            SectionTitle(context.tr('Your goal')),
            SegmentedButton<Goal>(
              segments: [
                for (final g in Goal.values) ButtonSegment(value: g, label: Text(g.label)),
              ],
              selected: {_goal},
              onSelectionChanged: (s) => setState(() => _goal = s.first),
            ),
            SectionTitle(context.tr('Activity level')),
            DropdownButtonFormField<ActivityLevel>(
              initialValue: _activity,
              isExpanded: true,
              decoration: const InputDecoration(),
              items: [
                for (final a in ActivityLevel.values)
                  DropdownMenuItem(
                    value: a,
                    child: Text('${a.label} - ${a.description}', overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => _activity = v ?? _activity),
            ),
            SectionTitle(context.tr('Diet preference')),
            Wrap(
              spacing: 8,
              children: [
                for (final d in DietType.values)
                  ChoiceChip(
                    label: Text(d.label),
                    selected: _diet == d,
                    onSelected: (_) => setState(() => _diet = d),
                  ),
              ],
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _save,
              child: Text(widget.isOnboarding ? 'Calculate my plan' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TargetsDialog extends StatelessWidget {
  const _TargetsDialog({required this.profile});
  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final t = profile.targets;
    Widget row(String l, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text(l), Text(v, style: const TextStyle(fontWeight: FontWeight.w700))],
          ),
        );
    return AlertDialog(
      title: Text('Hi ${profile.name}, your plan is ready'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row('BMI', '${t.bmi.toStringAsFixed(1)} (${t.bmiCategory})'),
          row('Daily calories', '${t.calories} kcal'),
          row('Protein', '${t.macros.proteinG} g'),
          row('Carbs', '${t.macros.carbsG} g'),
          row('Fat', '${t.macros.fatG} g'),
          row('Water', '${(t.waterMl / 1000).toStringAsFixed(2)} L'),
          const SizedBox(height: 8),
          const Text(
            'These are general wellness estimates, not medical advice.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.tr('Start')),
        ),
      ],
    );
  }
}
