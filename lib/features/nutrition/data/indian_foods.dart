// Built-in Indian food list. Values are approximate per ONE serving, based on
// typical home/restaurant portions and ICMR-NIN IFCT-style composition data.
// They are estimates for tracking, not lab values.

class FoodItem {
  const FoodItem(this.id, this.name, this.category, this.serving, this.kcal, this.protein,
      this.carbs, this.fat);
  final String id;
  final String name;
  final String category;
  final String serving; // e.g. "1 katori (150 g)"
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'serving': serving,
        'kcal': kcal,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
      };

  factory FoodItem.fromJson(Map<String, dynamic> j) => FoodItem(
        j['id'] as String,
        j['name'] as String,
        j['category'] as String? ?? 'Custom',
        j['serving'] as String? ?? '1 serving',
        (j['kcal'] as num).toDouble(),
        (j['protein'] as num? ?? 0).toDouble(),
        (j['carbs'] as num? ?? 0).toDouble(),
        (j['fat'] as num? ?? 0).toDouble(),
      );
}

const kFoodCategories = [
  'Breads & rotis',
  'Rice & grains',
  'Dals & legumes',
  'Vegetables',
  'Paneer & dairy',
  'Egg, chicken & fish',
  'Breakfast',
  'Snacks & street food',
  'Fruits & nuts',
  'Drinks',
  'Sweets',
  'Basics',
];

const List<FoodItem> kIndianFoods = [
  // Breads & rotis
  FoodItem('roti', 'Roti / Chapati', 'Breads & rotis', '1 medium (40 g)', 104, 3.1, 18, 2.5),
  FoodItem('phulka', 'Phulka (no oil)', 'Breads & rotis', '1 piece (30 g)', 80, 2.6, 16, 0.5),
  FoodItem('paratha', 'Plain paratha', 'Breads & rotis', '1 medium (60 g)', 180, 4, 26, 7),
  FoodItem('aloo_paratha', 'Aloo paratha', 'Breads & rotis', '1 medium (90 g)', 250, 5, 36, 10),
  FoodItem('naan', 'Naan', 'Breads & rotis', '1 piece (90 g)', 260, 8, 45, 5),
  FoodItem('puri', 'Puri', 'Breads & rotis', '1 piece (30 g)', 110, 2, 13, 5.5),
  FoodItem('thepla', 'Methi thepla', 'Breads & rotis', '1 piece (45 g)', 120, 3.5, 17, 4),
  FoodItem('bread_slice', 'Bread slice (white)', 'Breads & rotis', '1 slice (25 g)', 66, 2, 12, 0.8),
  FoodItem('brown_bread', 'Brown bread slice', 'Breads & rotis', '1 slice (28 g)', 70, 3, 12, 1),
  FoodItem('bhatura', 'Bhatura', 'Breads & rotis', '1 piece (80 g)', 280, 6, 36, 12),
  // Rice & grains
  FoodItem('rice', 'Steamed rice', 'Rice & grains', '1 katori (150 g)', 195, 4, 43, 0.4),
  FoodItem('brown_rice', 'Brown rice', 'Rice & grains', '1 katori (150 g)', 170, 4, 36, 1.4),
  FoodItem('pulao', 'Veg pulao', 'Rice & grains', '1 katori (150 g)', 220, 4, 36, 6),
  FoodItem('khichdi', 'Dal khichdi', 'Rice & grains', '1 katori (200 g)', 210, 8, 36, 4),
  FoodItem('curd_rice', 'Curd rice', 'Rice & grains', '1 katori (200 g)', 230, 6, 34, 7),
  FoodItem('lemon_rice', 'Lemon rice', 'Rice & grains', '1 katori (150 g)', 230, 4, 38, 7),
  FoodItem('veg_biryani', 'Veg biryani', 'Rice & grains', '1 plate (250 g)', 350, 8, 55, 11),
  FoodItem('chicken_biryani', 'Chicken biryani', 'Rice & grains', '1 plate (300 g)', 480, 24, 56, 17),
  FoodItem('oats', 'Oats porridge (cooked)', 'Rice & grains', '1 katori (200 g)', 150, 5, 26, 3),
  // Dals & legumes
  FoodItem('dal_tadka', 'Dal tadka (toor/moong)', 'Dals & legumes', '1 katori (150 g)', 150, 8, 20, 4.5),
  FoodItem('dal_makhani', 'Dal makhani', 'Dals & legumes', '1 katori (150 g)', 250, 9, 24, 13),
  FoodItem('rajma', 'Rajma curry', 'Dals & legumes', '1 katori (150 g)', 190, 9, 28, 4),
  FoodItem('chole', 'Chana masala', 'Dals & legumes', '1 katori (150 g)', 210, 9, 28, 7),
  FoodItem('sambar', 'Sambar', 'Dals & legumes', '1 katori (150 g)', 90, 4, 13, 2.5),
  FoodItem('kadhi', 'Kadhi', 'Dals & legumes', '1 katori (150 g)', 150, 5, 12, 9),
  FoodItem('sprouts', 'Sprouts salad', 'Dals & legumes', '1 katori (100 g)', 100, 7, 15, 1),
  FoodItem('moong_chilla', 'Moong dal chilla', 'Dals & legumes', '1 piece (80 g)', 110, 6, 14, 3),
  FoodItem('besan_chilla', 'Besan chilla', 'Dals & legumes', '1 piece (80 g)', 130, 6, 14, 5),
  // Vegetables
  FoodItem('mix_veg', 'Mixed veg sabzi', 'Vegetables', '1 katori (120 g)', 110, 3, 12, 5),
  FoodItem('aloo_sabzi', 'Aloo sabzi', 'Vegetables', '1 katori (120 g)', 150, 3, 22, 6),
  FoodItem('aloo_gobi', 'Aloo gobi', 'Vegetables', '1 katori (120 g)', 140, 3, 17, 7),
  FoodItem('bhindi', 'Bhindi masala', 'Vegetables', '1 katori (120 g)', 100, 2, 9, 6),
  FoodItem('baingan_bharta', 'Baingan bharta', 'Vegetables', '1 katori (120 g)', 110, 2, 10, 7),
  FoodItem('salad', 'Green salad', 'Vegetables', '1 bowl (100 g)', 25, 1, 5, 0.2),
  // Paneer & dairy
  FoodItem('paneer_bhurji', 'Paneer bhurji', 'Paneer & dairy', '1 katori (120 g)', 230, 12, 6, 17),
  FoodItem('paneer_butter', 'Paneer butter masala', 'Paneer & dairy', '1 katori (150 g)', 300, 12, 10, 23),
  FoodItem('palak_paneer', 'Palak paneer', 'Paneer & dairy', '1 katori (150 g)', 210, 10, 8, 15),
  FoodItem('paneer_raw', 'Paneer (raw)', 'Paneer & dairy', '50 g', 133, 9, 1, 10),
  FoodItem('curd', 'Curd / dahi', 'Paneer & dairy', '1 katori (100 g)', 60, 3.5, 4.7, 3.3),
  FoodItem('raita', 'Veg raita', 'Paneer & dairy', '1 katori (100 g)', 55, 3, 5, 2.5),
  FoodItem('milk', 'Milk (toned)', 'Paneer & dairy', '1 glass (200 ml)', 120, 6, 9, 6),
  FoodItem('ghee', 'Ghee', 'Paneer & dairy', '1 tsp (5 g)', 45, 0, 0, 5),
  FoodItem('butter', 'Butter', 'Paneer & dairy', '1 tsp (5 g)', 36, 0, 0, 4),
  // Egg, chicken & fish
  FoodItem('egg_boiled', 'Boiled egg', 'Egg, chicken & fish', '1 egg (50 g)', 78, 6, 0.6, 5),
  FoodItem('omelette', 'Omelette (2 eggs)', 'Egg, chicken & fish', '1 serving', 190, 12, 1, 15),
  FoodItem('egg_curry', 'Egg curry', 'Egg, chicken & fish', '1 katori (2 eggs)', 230, 13, 6, 17),
  FoodItem('chicken_curry', 'Chicken curry', 'Egg, chicken & fish', '1 katori (150 g)', 240, 20, 6, 15),
  FoodItem('butter_chicken', 'Butter chicken', 'Egg, chicken & fish', '1 katori (150 g)', 290, 18, 9, 20),
  FoodItem('tandoori_chicken', 'Tandoori chicken', 'Egg, chicken & fish', '2 pieces (150 g)', 260, 30, 4, 13),
  FoodItem('fish_curry', 'Fish curry', 'Egg, chicken & fish', '1 katori (150 g)', 200, 18, 5, 12),
  FoodItem('mutton_curry', 'Mutton curry', 'Egg, chicken & fish', '1 katori (150 g)', 310, 22, 5, 22),
  // Breakfast
  FoodItem('idli', 'Idli', 'Breakfast', '1 piece (40 g)', 58, 2, 12, 0.4),
  FoodItem('dosa', 'Plain dosa', 'Breakfast', '1 medium (80 g)', 135, 3, 22, 4),
  FoodItem('masala_dosa', 'Masala dosa', 'Breakfast', '1 medium (180 g)', 250, 5, 38, 9),
  FoodItem('uttapam', 'Uttapam', 'Breakfast', '1 medium (100 g)', 170, 5, 27, 5),
  FoodItem('medu_vada', 'Medu vada', 'Breakfast', '1 piece (50 g)', 135, 4, 14, 7),
  FoodItem('upma', 'Upma', 'Breakfast', '1 katori (150 g)', 190, 4, 28, 7),
  FoodItem('poha', 'Poha', 'Breakfast', '1 katori (150 g)', 180, 3, 30, 5),
  FoodItem('cornflakes', 'Cornflakes with milk', 'Breakfast', '1 bowl', 220, 7, 40, 3),
  // Snacks & street food
  FoodItem('samosa', 'Samosa', 'Snacks & street food', '1 piece (60 g)', 260, 4, 24, 17),
  FoodItem('pakora', 'Pakora / bhajiya', 'Snacks & street food', '4 pieces (80 g)', 200, 5, 18, 12),
  FoodItem('vada_pav', 'Vada pav', 'Snacks & street food', '1 piece', 290, 6, 41, 11),
  FoodItem('pav_bhaji', 'Pav bhaji', 'Snacks & street food', '1 plate', 400, 9, 55, 16),
  FoodItem('pani_puri', 'Pani puri', 'Snacks & street food', '6 pieces', 180, 3, 30, 5),
  FoodItem('bhel', 'Bhel puri', 'Snacks & street food', '1 plate', 250, 6, 40, 7),
  FoodItem('dhokla', 'Dhokla', 'Snacks & street food', '2 pieces (80 g)', 160, 6, 24, 4),
  FoodItem('chole_bhature', 'Chole bhature', 'Snacks & street food', '1 plate', 500, 14, 60, 22),
  FoodItem('veg_sandwich', 'Veg sandwich', 'Snacks & street food', '1 sandwich', 230, 7, 32, 8),
  FoodItem('maggi', 'Instant noodles', 'Snacks & street food', '1 pack (70 g)', 350, 8, 47, 14),
  FoodItem('roasted_chana', 'Roasted chana', 'Snacks & street food', '30 g', 110, 6, 18, 2),
  FoodItem('marie', 'Marie biscuit', 'Snacks & street food', '1 piece', 30, 0.6, 5, 0.8),
  // Fruits & nuts
  FoodItem('banana', 'Banana', 'Fruits & nuts', '1 medium (100 g)', 105, 1.3, 27, 0.4),
  FoodItem('apple', 'Apple', 'Fruits & nuts', '1 medium (150 g)', 95, 0.5, 25, 0.3),
  FoodItem('mango', 'Mango', 'Fruits & nuts', '1 medium (200 g)', 130, 1, 33, 0.5),
  FoodItem('orange', 'Orange', 'Fruits & nuts', '1 medium (130 g)', 62, 1.2, 15, 0.2),
  FoodItem('papaya', 'Papaya', 'Fruits & nuts', '1 katori (150 g)', 60, 0.7, 15, 0.2),
  FoodItem('guava', 'Guava', 'Fruits & nuts', '1 medium (100 g)', 68, 2.6, 14, 1),
  FoodItem('watermelon', 'Watermelon', 'Fruits & nuts', '1 cup (150 g)', 46, 0.9, 11, 0.2),
  FoodItem('grapes', 'Grapes', 'Fruits & nuts', '1 katori (100 g)', 70, 0.7, 18, 0.2),
  FoodItem('almonds', 'Almonds', 'Fruits & nuts', '10 pieces (12 g)', 70, 2.5, 2.5, 6),
  FoodItem('cashew', 'Cashew', 'Fruits & nuts', '10 pieces (15 g)', 85, 2.7, 4.5, 6.8),
  FoodItem('peanuts', 'Peanuts', 'Fruits & nuts', '1 handful (30 g)', 170, 8, 5, 14),
  // Drinks
  FoodItem('chai', 'Chai (milk + sugar)', 'Drinks', '1 cup (150 ml)', 70, 2, 10, 2.5),
  FoodItem('chai_nosugar', 'Chai (no sugar)', 'Drinks', '1 cup (150 ml)', 45, 2, 4, 2.5),
  FoodItem('black_coffee', 'Black coffee', 'Drinks', '1 cup', 5, 0.3, 0.8, 0),
  FoodItem('coffee_milk', 'Coffee with milk & sugar', 'Drinks', '1 cup (150 ml)', 80, 2.5, 11, 3),
  FoodItem('buttermilk', 'Buttermilk / chaas', 'Drinks', '1 glass (200 ml)', 40, 2, 3, 1.5),
  FoodItem('lassi', 'Sweet lassi', 'Drinks', '1 glass (200 ml)', 190, 6, 28, 6),
  FoodItem('coconut_water', 'Coconut water', 'Drinks', '1 glass (200 ml)', 45, 0.4, 10, 0.2),
  FoodItem('soft_drink', 'Soft drink', 'Drinks', '1 can (330 ml)', 140, 0, 35, 0),
  FoodItem('fruit_juice', 'Fruit juice', 'Drinks', '1 glass (200 ml)', 100, 0.5, 24, 0.2),
  FoodItem('protein_shake', 'Whey protein shake', 'Drinks', '1 scoop (30 g)', 120, 24, 3, 1.5),
  // Sweets
  FoodItem('gulab_jamun', 'Gulab jamun', 'Sweets', '1 piece', 150, 2, 22, 6),
  FoodItem('jalebi', 'Jalebi', 'Sweets', '1 piece (30 g)', 150, 1, 28, 4),
  FoodItem('rasgulla', 'Rasgulla', 'Sweets', '1 piece', 125, 3, 25, 1.5),
  FoodItem('kheer', 'Kheer', 'Sweets', '1 katori (120 g)', 220, 5, 32, 8),
  FoodItem('halwa', 'Suji halwa', 'Sweets', '1 katori (100 g)', 300, 3, 40, 14),
  FoodItem('laddu', 'Besan laddu', 'Sweets', '1 piece (40 g)', 180, 3, 22, 9),
  FoodItem('ice_cream', 'Ice cream', 'Sweets', '1 scoop (70 g)', 140, 2, 16, 7),
  // Basics
  FoodItem('sugar', 'Sugar', 'Basics', '1 tsp (5 g)', 20, 0, 5, 0),
  FoodItem('oil', 'Cooking oil', 'Basics', '1 tsp (5 g)', 45, 0, 0, 5),
];
