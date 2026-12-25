import 'package:material_ui/material_ui.dart';

class HabitIconOption {
  const HabitIconOption(this.key, this.icon);

  final String key;
  final IconData icon;
}

/// Curated vibrant color palette inspired by Habit360 cards and charts.
const List<Color> habitColorPalette = [
  Color(0xFFF6C36B), // Warm Gold (Wake up early)
  Color(0xFF38A5FF), // Electric Blue (Journaling)
  Color(0xFF9C7AFF), // Lavender Purple (Meditation)
  Color(0xFFF28AB2), // Rose Pink (Self care)
  Color(0xFF00C9A7), // Mint Teal (Health)
  Color(0xFFFF7A59), // Coral Orange (Fitness)
  Color(0xFF4CD97B), // Emerald Green (Islamic / Nature)
  Color(0xFF4ADEDE), // Aqua Cyan (Water)
  Color(0xFFFF5C77), // Crimson (Quit habits)
  Color(0xFFFFA94D), // Tangerine (Study)
  Color(0xFF6C72FF), // Periwinkle Indigo (Focus)
  Color(0xFFA3E635), // Fresh Lime (Nutrition)
];

const List<HabitIconOption> habitIconOptions = [
  HabitIconOption('sun', Icons.wb_sunny_outlined),
  HabitIconOption('book', Icons.menu_book_rounded),
  HabitIconOption('water', Icons.water_drop_outlined),
  HabitIconOption('fitness', Icons.fitness_center_rounded),
  HabitIconOption('run', Icons.directions_run_rounded),
  HabitIconOption('meditate', Icons.self_improvement_rounded),
  HabitIconOption('mosque', Icons.mosque_outlined),
  HabitIconOption('moon', Icons.nightlight_outlined),
  HabitIconOption('journal', Icons.article_outlined),
  HabitIconOption('study', Icons.school_outlined),
  HabitIconOption('code', Icons.code_rounded),
  HabitIconOption('heart', Icons.favorite_outline_rounded),
  HabitIconOption('apple', Icons.eco_outlined),
  HabitIconOption('walk', Icons.directions_walk_rounded),
  HabitIconOption('bike', Icons.directions_bike_rounded),
  HabitIconOption('sleep', Icons.bedtime_outlined),
  HabitIconOption('music', Icons.music_note_rounded),
  HabitIconOption('brush', Icons.brush_outlined),
  HabitIconOption('money', Icons.savings_outlined),
  HabitIconOption('clean', Icons.cleaning_services_outlined),
  HabitIconOption('phone_off', Icons.phonelink_erase_outlined),
  HabitIconOption('smoke_free', Icons.smoke_free_rounded),
  HabitIconOption('no_food', Icons.no_food_outlined),
  HabitIconOption('coffee', Icons.local_cafe_outlined),
  HabitIconOption('brain', Icons.psychology_outlined),
  HabitIconOption('language', Icons.translate_rounded),
  HabitIconOption('call', Icons.call_outlined),
  HabitIconOption('family', Icons.diversity_1_outlined),
  HabitIconOption('pill', Icons.medication_outlined),
  HabitIconOption('star', Icons.auto_awesome_outlined),
  HabitIconOption('bolt', Icons.bolt_rounded),
  HabitIconOption('target', Icons.track_changes_rounded),
  HabitIconOption('timer', Icons.timer_outlined),
  HabitIconOption('check', Icons.check_circle_outline_rounded),
  HabitIconOption('shield', Icons.shield_outlined),
  HabitIconOption('smile', Icons.sentiment_satisfied_alt_outlined),
];

IconData iconDataForKey(String key) {
  for (final option in habitIconOptions) {
    if (option.key == key) return option.icon;
  }
  return Icons.auto_awesome_outlined;
}
