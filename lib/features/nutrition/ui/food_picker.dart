import 'package:material_ui/material_ui.dart';

import '../data/indian_foods.dart';

/// Search sheet that returns the chosen food (or null).
Future<FoodItem?> pickFood(BuildContext context, List<FoodItem> foods,
    {String title = 'Choose a food'}) {
  return showModalBottomSheet<FoodItem>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _FoodPickerSheet(foods: foods, title: title),
  );
}

class _FoodPickerSheet extends StatefulWidget {
  const _FoodPickerSheet({required this.foods, required this.title});
  final List<FoodItem> foods;
  final String title;

  @override
  State<_FoodPickerSheet> createState() => _FoodPickerSheetState();
}

class _FoodPickerSheetState extends State<_FoodPickerSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final list = q.isEmpty
        ? widget.foods.take(80).toList()
        : widget.foods
            .where((f) => f.name.toLowerCase().contains(q) || f.category.toLowerCase().contains(q))
            .take(80)
            .toList();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(
            children: [
              Text(widget.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: TextField(
                  autofocus: true,
                  onChanged: (v) => setState(() => _q = v),
                  decoration: const InputDecoration(
                    hintText: 'Search foods',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const Center(child: Text('No foods found'))
                    : ListView.builder(
                        itemCount: list.length,
                        itemBuilder: (_, i) => ListTile(
                          title: Text(list[i].name),
                          subtitle: Text('${list[i].serving}  -  ${list[i].kcal.round()} kcal'),
                          onTap: () => Navigator.pop(context, list[i]),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
