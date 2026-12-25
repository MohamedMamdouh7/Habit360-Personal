import 'package:material_ui/material_ui.dart';
import '../models/habit.dart';
import 'habit_presets.dart';

class RoutineBundle {
  const RoutineBundle({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.subtitleEn,
    required this.subtitleAr,
    required this.icon,
    required this.color,
    required this.presets,
  });

  final String id;
  final String titleEn;
  final String titleAr;
  final String subtitleEn;
  final String subtitleAr;
  final IconData icon;
  final Color color;
  final List<HabitPreset> presets;

  String title(bool isAr) => isAr ? titleAr : titleEn;
  String subtitle(bool isAr) => isAr ? subtitleAr : subtitleEn;
}

const List<RoutineBundle> routineBundles = [
  RoutineBundle(
    id: 'bundle_morning',
    titleEn: 'Dawn & Morning Routine',
    titleAr: 'روتين الفجر والصباح',
    subtitleEn: 'Pray Fajr, Adhkar, hydrate & start energized',
    subtitleAr: 'صلاة الفجر، الأذكار، الماء وبداية يوم نشيطة',
    icon: Icons.wb_twilight_rounded,
    color: Color(0xFFF6C36B),
    presets: [
      HabitPreset(
        titleEn: 'Pray Fajr on time',
        titleAr: 'صلاة الفجر في وقتها',
        iconKey: 'mosque',
        colorValue: 0xFF00C9A7,
        timeOfDay: TimeOfDayGroup.morning,
      ),
      HabitPreset(
        titleEn: 'Morning Adhkar',
        titleAr: 'أذكار الصباح',
        iconKey: 'sun',
        colorValue: 0xFFF6C36B,
        timeOfDay: TimeOfDayGroup.morning,
      ),
      HabitPreset(
        titleEn: 'Drink 2 glasses of water',
        titleAr: 'شرب كوبين ماء صباحاً',
        iconKey: 'water',
        colorValue: 0xFF4ADEDE,
        dailyTargetCount: 2,
        timeOfDay: TimeOfDayGroup.morning,
      ),
    ],
  ),
  RoutineBundle(
    id: 'bundle_study',
    titleEn: 'Deep Study & Focus',
    titleAr: 'روتين المذاكرة والامتحانات',
    subtitleEn: 'Study block, flashcard review & phone-free',
    subtitleAr: 'مذاكرة مركزة، مراجعة الملاحظات وبدون مشتتات',
    icon: Icons.school_outlined,
    color: Color(0xFF6C72FF),
    presets: [
      HabitPreset(
        titleEn: 'Study 1 hour deeply',
        titleAr: 'مذاكرة ساعة بتركيز عميق',
        iconKey: 'study',
        colorValue: 0xFF6C72FF,
        timeOfDay: TimeOfDayGroup.afternoon,
      ),
      HabitPreset(
        titleEn: 'Review notes / flashcards',
        titleAr: 'مراجعة الملاحظات والبطاقات',
        iconKey: 'book',
        colorValue: 0xFFFFA94D,
        timeOfDay: TimeOfDayGroup.evening,
      ),
      HabitPreset(
        titleEn: 'No mindless scrolling',
        titleAr: 'تجنب تصفح السوشيال ميديا',
        iconKey: 'phone_off',
        colorValue: 0xFF9C7AFF,
        goalKind: HabitGoalKind.quit,
        timeOfDay: TimeOfDayGroup.anytime,
      ),
    ],
  ),
  RoutineBundle(
    id: 'bundle_sleep',
    titleEn: 'Healthy Sleep Wind-Down',
    titleAr: 'روتين ما قبل النوم',
    subtitleEn: 'Evening Adhkar, no screens & sleep before 11 PM',
    subtitleAr: 'أذكار المساء، إبعاد الهاتف ونوم مبكر وهادئ',
    icon: Icons.bedtime_outlined,
    color: Color(0xFF9C7AFF),
    presets: [
      HabitPreset(
        titleEn: 'Evening Adhkar',
        titleAr: 'أذكار المساء',
        iconKey: 'moon',
        colorValue: 0xFF9C7AFF,
        timeOfDay: TimeOfDayGroup.evening,
      ),
      HabitPreset(
        titleEn: 'No phone 30 min before bed',
        titleAr: 'بدون هاتف قبل النوم بـ ٣٠ دقيقة',
        iconKey: 'phone_off',
        colorValue: 0xFF00C9A7,
        timeOfDay: TimeOfDayGroup.evening,
      ),
      HabitPreset(
        titleEn: 'Sleep before 11:00 PM',
        titleAr: 'النوم قبل الساعة ١١ مساءً',
        iconKey: 'sleep',
        colorValue: 0xFF6C72FF,
        timeOfDay: TimeOfDayGroup.evening,
      ),
    ],
  ),
  RoutineBundle(
    id: 'bundle_fitness',
    titleEn: 'Fitness Kickstart',
    titleAr: 'بداية اللياقة والصحة',
    subtitleEn: 'Gym 4x/week, daily walk & no junk food',
    subtitleAr: 'جيم ٤ مرات أسبوعياً، مشي يومي وبدون وجبات سريعة',
    icon: Icons.fitness_center_rounded,
    color: Color(0xFF4CD97B),
    presets: [
      HabitPreset(
        titleEn: 'Go to the gym',
        titleAr: 'الذهاب إلى الجيم',
        iconKey: 'fitness',
        colorValue: 0xFFFF7A59,
        scheduleType: HabitScheduleType.weekly,
        targetPerPeriod: 4,
        timeOfDay: TimeOfDayGroup.afternoon,
      ),
      HabitPreset(
        titleEn: 'Walk 8,000 steps',
        titleAr: 'المشي ٨٠٠٠ خطوة',
        iconKey: 'walk',
        colorValue: 0xFF4CD97B,
        timeOfDay: TimeOfDayGroup.anytime,
      ),
      HabitPreset(
        titleEn: 'No junk food',
        titleAr: 'التوقف عن الوجبات السريعة',
        iconKey: 'no_food',
        colorValue: 0xFFF28AB2,
        goalKind: HabitGoalKind.quit,
        timeOfDay: TimeOfDayGroup.anytime,
      ),
    ],
  ),
];
