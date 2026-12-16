// Activity catalogue with MET values (energy cost relative to rest), based on
// the Compendium of Physical Activities. Values are typical averages: real
// effort varies, so calories are estimates.

class WorkoutType {
  const WorkoutType(this.id, this.name, this.met, [this.group = 'Other']);
  final String id;
  final String name;
  final double met;
  final String group;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'met': met, 'group': group};

  factory WorkoutType.fromJson(Map<String, dynamic> j) => WorkoutType(
        j['id'] as String,
        j['name'] as String,
        (j['met'] as num).toDouble(),
        j['group'] as String? ?? 'Custom',
      );
}

const kCustomGroup = 'My activities';

const kWorkoutTypes = <WorkoutType>[
  // Walking and running
  WorkoutType('walk', 'Walking', 3.5, 'Walking & running'),
  WorkoutType('brisk_walk', 'Brisk walking', 4.3, 'Walking & running'),
  WorkoutType('walk_slow', 'Slow walking (stroll)', 2.5, 'Walking & running'),
  WorkoutType('walk_fast', 'Fast walking (6.5 km/h)', 5.0, 'Walking & running'),
  WorkoutType('power_walk', 'Power walking', 6.0, 'Walking & running'),
  WorkoutType('walk_uphill', 'Walking uphill', 6.0, 'Walking & running'),
  WorkoutType('walk_dog', 'Walking the dog', 3.0, 'Walking & running'),
  WorkoutType('walk_treadmill', 'Treadmill walking', 4.0, 'Walking & running'),
  WorkoutType('nordic_walk', 'Nordic walking', 5.0, 'Walking & running'),
  WorkoutType('hike', 'Hiking', 6.0, 'Walking & running'),
  WorkoutType('trek', 'Trekking with backpack', 7.0, 'Walking & running'),
  WorkoutType('run', 'Running', 9.8, 'Walking & running'),
  WorkoutType('jog', 'Jogging', 7.0, 'Walking & running'),
  WorkoutType('run_slow', 'Running 8 km/h', 8.3, 'Walking & running'),
  WorkoutType('run_fast', 'Running 12 km/h', 11.8, 'Walking & running'),
  WorkoutType('run_treadmill', 'Treadmill running', 9.0, 'Walking & running'),
  WorkoutType('run_trail', 'Trail running', 9.0, 'Walking & running'),
  WorkoutType('sprint', 'Sprints / track intervals', 13.0, 'Walking & running'),
  WorkoutType('stairs', 'Climbing stairs', 8.0, 'Walking & running'),
  WorkoutType('stairs_down', 'Walking down stairs', 3.5, 'Walking & running'),
  WorkoutType('marathon_walk', 'Pilgrimage / long walk', 4.0, 'Walking & running'),

  // Cycling
  WorkoutType('cycle', 'Cycling', 7.5, 'Cycling'),
  WorkoutType('cycle_leisure', 'Cycling, leisure (<16 km/h)', 4.0, 'Cycling'),
  WorkoutType('cycle_moderate', 'Cycling, moderate (16-19 km/h)', 6.8, 'Cycling'),
  WorkoutType('cycle_fast', 'Cycling, fast (22-25 km/h)', 10.0, 'Cycling'),
  WorkoutType('cycle_race', 'Cycling, racing (>30 km/h)', 15.8, 'Cycling'),
  WorkoutType('cycle_commute', 'Cycling to work', 6.8, 'Cycling'),
  WorkoutType('cycle_mtb', 'Mountain biking', 8.5, 'Cycling'),
  WorkoutType('cycle_stationary', 'Stationary bike, moderate', 6.8, 'Cycling'),
  WorkoutType('cycle_stationary_hard', 'Stationary bike, vigorous', 8.8, 'Cycling'),
  WorkoutType('spin_class', 'Spinning class', 8.5, 'Cycling'),
  WorkoutType('cycle_rickshaw', 'Cycle rickshaw (pulling)', 6.0, 'Cycling'),

  // Gym and strength
  WorkoutType('strength', 'Gym / strength training', 5.0, 'Gym & strength'),
  WorkoutType('weights_light', 'Weight lifting, light', 3.5, 'Gym & strength'),
  WorkoutType('weights_heavy', 'Weight lifting, vigorous', 6.0, 'Gym & strength'),
  WorkoutType('bodyweight', 'Bodyweight exercises', 4.5, 'Gym & strength'),
  WorkoutType('pushups', 'Push-ups / sit-ups', 3.8, 'Gym & strength'),
  WorkoutType('pullups', 'Pull-ups', 4.0, 'Gym & strength'),
  WorkoutType('circuit', 'Circuit training', 8.0, 'Gym & strength'),
  WorkoutType('crossfit', 'CrossFit', 8.5, 'Gym & strength'),
  WorkoutType('hiit', 'HIIT', 8.0, 'Gym & strength'),
  WorkoutType('tabata', 'Tabata', 8.5, 'Gym & strength'),
  WorkoutType('bootcamp', 'Boot camp', 8.0, 'Gym & strength'),
  WorkoutType('kettlebell', 'Kettlebell workout', 9.8, 'Gym & strength'),
  WorkoutType('resistance_band', 'Resistance band workout', 3.5, 'Gym & strength'),
  WorkoutType('core', 'Core / abs workout', 3.8, 'Gym & strength'),
  WorkoutType('plank', 'Planks', 3.5, 'Gym & strength'),
  WorkoutType('stretching', 'Stretching', 2.3, 'Gym & strength'),
  WorkoutType('warmup', 'Warm-up / mobility', 3.0, 'Gym & strength'),
  WorkoutType('elliptical', 'Elliptical trainer', 5.0, 'Gym & strength'),
  WorkoutType('rowing_machine', 'Rowing machine', 7.0, 'Gym & strength'),
  WorkoutType('stair_machine', 'Stair climber machine', 9.0, 'Gym & strength'),
  WorkoutType('skipping', 'Skipping rope', 11.0, 'Gym & strength'),
  WorkoutType('jumping_jacks', 'Jumping jacks', 8.0, 'Gym & strength'),
  WorkoutType('burpees', 'Burpees', 10.0, 'Gym & strength'),
  WorkoutType('battle_ropes', 'Battle ropes', 10.0, 'Gym & strength'),
  WorkoutType('trampoline', 'Trampoline / rebounder', 3.5, 'Gym & strength'),

  // Yoga and mind-body
  WorkoutType('yoga', 'Yoga', 2.5, 'Yoga & mind-body'),
  WorkoutType('surya', 'Surya namaskar', 3.3, 'Yoga & mind-body'),
  WorkoutType('yoga_power', 'Power yoga', 4.0, 'Yoga & mind-body'),
  WorkoutType('hatha_yoga', 'Hatha yoga', 2.5, 'Yoga & mind-body'),
  WorkoutType('hot_yoga', 'Hot yoga', 4.0, 'Yoga & mind-body'),
  WorkoutType('pranayama', 'Pranayama / breathing', 1.8, 'Yoga & mind-body'),
  WorkoutType('meditation', 'Meditation', 1.3, 'Yoga & mind-body'),
  WorkoutType('pilates', 'Pilates', 3.0, 'Yoga & mind-body'),
  WorkoutType('tai_chi', 'Tai chi', 3.0, 'Yoga & mind-body'),
  WorkoutType('qigong', 'Qigong', 2.5, 'Yoga & mind-body'),
  WorkoutType('barre', 'Barre', 3.5, 'Yoga & mind-body'),
  WorkoutType('foam_rolling', 'Foam rolling / recovery', 2.0, 'Yoga & mind-body'),

  // Water
  WorkoutType('swim', 'Swimming', 6.0, 'Water'),
  WorkoutType('swim_leisure', 'Swimming, leisurely', 4.5, 'Water'),
  WorkoutType('swim_laps', 'Swimming laps, vigorous', 9.8, 'Water'),
  WorkoutType('swim_breast', 'Breaststroke', 10.3, 'Water'),
  WorkoutType('swim_back', 'Backstroke', 9.5, 'Water'),
  WorkoutType('aqua_aerobics', 'Water aerobics', 5.5, 'Water'),
  WorkoutType('water_walking', 'Walking in water', 4.5, 'Water'),
  WorkoutType('water_polo', 'Water polo', 10.0, 'Water'),
  WorkoutType('kayak', 'Kayaking', 5.0, 'Water'),
  WorkoutType('canoe', 'Canoeing', 4.0, 'Water'),
  WorkoutType('rowing', 'Rowing (boat)', 7.0, 'Water'),
  WorkoutType('sup', 'Stand-up paddle boarding', 6.0, 'Water'),
  WorkoutType('surf', 'Surfing', 3.0, 'Water'),
  WorkoutType('sail', 'Sailing', 3.0, 'Water'),
  WorkoutType('rafting', 'White-water rafting', 5.0, 'Water'),
  WorkoutType('snorkel', 'Snorkelling', 5.0, 'Water'),
  WorkoutType('scuba', 'Scuba diving', 7.0, 'Water'),

  // Ball and racket sports
  WorkoutType('badminton', 'Badminton', 5.5, 'Sports'),
  WorkoutType('badminton_comp', 'Badminton, competitive', 7.0, 'Sports'),
  WorkoutType('cricket', 'Cricket', 4.8, 'Sports'),
  WorkoutType('cricket_bowling', 'Cricket, bowling', 6.0, 'Sports'),
  WorkoutType('football', 'Football', 7.0, 'Sports'),
  WorkoutType('football_casual', 'Football, casual', 5.0, 'Sports'),
  WorkoutType('futsal', 'Futsal / 5-a-side', 8.0, 'Sports'),
  WorkoutType('basketball', 'Basketball', 6.5, 'Sports'),
  WorkoutType('basketball_shoot', 'Basketball, shooting hoops', 4.5, 'Sports'),
  WorkoutType('volleyball', 'Volleyball', 3.0, 'Sports'),
  WorkoutType('beach_volleyball', 'Beach volleyball', 8.0, 'Sports'),
  WorkoutType('tennis', 'Tennis', 7.3, 'Sports'),
  WorkoutType('tennis_doubles', 'Tennis, doubles', 6.0, 'Sports'),
  WorkoutType('table_tennis', 'Table tennis', 4.0, 'Sports'),
  WorkoutType('squash', 'Squash', 7.3, 'Sports'),
  WorkoutType('hockey', 'Hockey (field)', 7.8, 'Sports'),
  WorkoutType('kabaddi', 'Kabaddi', 7.0, 'Sports'),
  WorkoutType('kho_kho', 'Kho-kho', 6.5, 'Sports'),
  WorkoutType('handball', 'Handball', 8.0, 'Sports'),
  WorkoutType('rugby', 'Rugby', 8.3, 'Sports'),
  WorkoutType('baseball', 'Baseball / softball', 5.0, 'Sports'),
  WorkoutType('golf', 'Golf (walking)', 4.8, 'Sports'),
  WorkoutType('golf_cart', 'Golf (with cart)', 3.5, 'Sports'),
  WorkoutType('frisbee', 'Frisbee', 3.0, 'Sports'),
  WorkoutType('ultimate', 'Ultimate frisbee', 8.0, 'Sports'),
  WorkoutType('bowling', 'Bowling', 3.0, 'Sports'),
  WorkoutType('archery', 'Archery', 4.3, 'Sports'),
  WorkoutType('shooting', 'Target shooting', 2.5, 'Sports'),
  WorkoutType('pickleball', 'Pickleball', 4.8, 'Sports'),
  WorkoutType('lagori', 'Lagori / seven stones', 5.0, 'Sports'),
  WorkoutType('carrom', 'Carrom / board games', 1.8, 'Sports'),
  WorkoutType('chess', 'Chess', 1.5, 'Sports'),

  // Martial arts and combat
  WorkoutType('boxing_bag', 'Boxing, punching bag', 5.5, 'Martial arts'),
  WorkoutType('boxing_sparring', 'Boxing, sparring', 7.8, 'Martial arts'),
  WorkoutType('kickboxing', 'Kickboxing', 10.3, 'Martial arts'),
  WorkoutType('karate', 'Karate', 10.3, 'Martial arts'),
  WorkoutType('taekwondo', 'Taekwondo', 10.3, 'Martial arts'),
  WorkoutType('judo', 'Judo', 10.3, 'Martial arts'),
  WorkoutType('kalaripayattu', 'Kalaripayattu', 8.0, 'Martial arts'),
  WorkoutType('wrestling', 'Wrestling / kushti', 6.0, 'Martial arts'),
  WorkoutType('mma', 'Mixed martial arts', 10.0, 'Martial arts'),
  WorkoutType('fencing', 'Fencing', 6.0, 'Martial arts'),
  WorkoutType('self_defence', 'Self-defence class', 5.0, 'Martial arts'),

  // Dance and aerobics
  WorkoutType('dance', 'Zumba / dance', 5.5, 'Dance & aerobics'),
  WorkoutType('aerobics', 'Aerobics, general', 6.5, 'Dance & aerobics'),
  WorkoutType('aerobics_low', 'Low-impact aerobics', 5.0, 'Dance & aerobics'),
  WorkoutType('zumba', 'Zumba', 6.5, 'Dance & aerobics'),
  WorkoutType('bollywood_dance', 'Bollywood dance', 5.5, 'Dance & aerobics'),
  WorkoutType('bharatanatyam', 'Bharatanatyam / classical dance', 5.0, 'Dance & aerobics'),
  WorkoutType('garba', 'Garba / dandiya', 6.0, 'Dance & aerobics'),
  WorkoutType('bhangra', 'Bhangra', 7.0, 'Dance & aerobics'),
  WorkoutType('folk_dance', 'Folk dance', 4.5, 'Dance & aerobics'),
  WorkoutType('ballroom', 'Ballroom dancing', 4.5, 'Dance & aerobics'),
  WorkoutType('salsa', 'Salsa / latin dance', 6.0, 'Dance & aerobics'),
  WorkoutType('hiphop', 'Hip-hop dance', 6.0, 'Dance & aerobics'),
  WorkoutType('step_aerobics', 'Step aerobics', 8.5, 'Dance & aerobics'),

  // Outdoors and adventure
  WorkoutType('rock_climb', 'Rock climbing', 8.0, 'Outdoors'),
  WorkoutType('climb_indoor', 'Indoor climbing / bouldering', 7.5, 'Outdoors'),
  WorkoutType('mountaineering', 'Mountaineering', 8.0, 'Outdoors'),
  WorkoutType('horse_riding', 'Horse riding', 5.5, 'Outdoors'),
  WorkoutType('skating', 'Roller skating / blading', 7.0, 'Outdoors'),
  WorkoutType('ice_skating', 'Ice skating', 5.5, 'Outdoors'),
  WorkoutType('skateboard', 'Skateboarding', 5.0, 'Outdoors'),
  WorkoutType('ski', 'Skiing', 7.0, 'Outdoors'),
  WorkoutType('snowboard', 'Snowboarding', 5.3, 'Outdoors'),
  WorkoutType('paragliding', 'Paragliding', 3.5, 'Outdoors'),
  WorkoutType('zipline', 'Zip-lining / adventure park', 4.0, 'Outdoors'),
  WorkoutType('fishing', 'Fishing', 3.0, 'Outdoors'),
  WorkoutType('bird_watching', 'Bird watching walk', 2.5, 'Outdoors'),
  WorkoutType('geocaching', 'Orienteering / geocaching', 6.5, 'Outdoors'),

  // Home, work and daily life
  WorkoutType('housework', 'Housework (cleaning)', 3.3, 'Home & daily'),
  WorkoutType('sweeping', 'Sweeping / mopping', 3.3, 'Home & daily'),
  WorkoutType('washing_clothes', 'Washing clothes by hand', 3.3, 'Home & daily'),
  WorkoutType('cooking', 'Cooking', 1.8, 'Home & daily'),
  WorkoutType('gardening', 'Gardening', 3.8, 'Home & daily'),
  WorkoutType('digging', 'Digging / heavy gardening', 5.0, 'Home & daily'),
  WorkoutType('lawn_mowing', 'Mowing the lawn', 5.5, 'Home & daily'),
  WorkoutType('carrying_load', 'Carrying loads upstairs', 7.5, 'Home & daily'),
  WorkoutType('moving_house', 'Moving furniture / boxes', 5.8, 'Home & daily'),
  WorkoutType('painting', 'Painting / home repair', 4.5, 'Home & daily'),
  WorkoutType('childcare', 'Playing with children', 3.5, 'Home & daily'),
  WorkoutType('farm_work', 'Farm work', 5.5, 'Home & daily'),
  WorkoutType('shopping_walk', 'Shopping on foot', 2.3, 'Home & daily'),
  WorkoutType('standing_desk', 'Standing at work', 1.8, 'Home & daily'),
  WorkoutType('desk_work', 'Desk work', 1.3, 'Home & daily'),
  WorkoutType('pushing_cart', 'Pushing a cart / stroller', 3.5, 'Home & daily'),
  WorkoutType('other', 'Other', 4.0, 'Other'),
];

/// Built-in activity by id, or null.
WorkoutType? builtInWorkoutType(String id) {
  for (final t in kWorkoutTypes) {
    if (t.id == id) return t;
  }
  return null;
}

/// Group names in catalogue order.
List<String> workoutGroups(Iterable<WorkoutType> types) {
  final seen = <String>[];
  for (final t in types) {
    if (!seen.contains(t.group)) seen.add(t.group);
  }
  return seen;
}
