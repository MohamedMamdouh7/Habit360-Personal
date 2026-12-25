# Habit360 Personal (عاداتي)

A personal, offline-first bilingual (**Arabic RTL / English LTR**) habit tracker built with **Flutter**, inspired by Habit360.

## Features

- **5 Themes + Custom Accent Color**: Dark Blue, Dark, Purple, Pink, Light, plus custom accent color override and bundled **Cairo** font (100% offline).
- **Starry Night Backdrop**: Animated night sky with twinkling stars, crescent moon, drifting clouds, and mountain silhouettes behind the Today header (toggled strictly from Settings).
- **Habit Tracking**:
  - Build positive habits & break bad habits (Quit mode with money/time saved tracker in EGP & minutes).
  - Daily (specific weekdays or daily target counters), Weekly (`N×/week`), and Monthly (`N×/month`) schedules.
  - **Routine Sub-steps (Checklist)** inside habits (auto-completes parent habit when all steps are checked).
  - **Swipe actions**: Swipe to mark **Done ✓** or **Skip / Freeze ❄️** (protects streaks and excludes frozen days from completion %).
  - Optional **Monthly Freeze Quota**.
  - **Undo** SnackBar, haptics, and celebratory **Confetti** animation on 100% completion.
  - **Drag & Drop reordering** and **Daily notes** per habit/date.
- **105+ Ready-made Presets & Routine Bundles**: 7 categories (including Islamic, Health & Fitness, Productivity, Personal Development, Break Bad Habits) plus 4 one-tap routine bundles.
- **Pomodoro Focus Timer & To-Do List**:
  - Concentric ring timer with Focus / Short Break / Long Break, habit linking, session naming, history, and **Full-Screen Zen Mode**.
  - Priority-tagged To-Do list (`High` / `Medium` / `Low`) with Undo delete.
- **Statistics & Insights**:
  - Weekly comparison card, **Weekly Review** (top habit & habit needing focus), **Streak Milestones** (7 / 21 / 30 / 100 days), interactive connected monthly **Streak Calendar**, 16-week **Consistency Heatmap**, and vertical capsule completion graph.
  - Configurable **First Day of Week** (Saturday / Sunday / Monday).
- **Reminders & Android Home Widget**:
  - Per-weekday local reminders with interactive notification actions (**Done**, **Skip**, **Snooze 15m**).
  - Customizable morning & evening summary reminder times.
  - Native Android Home Screen Widget (`HabitWidgetProvider.kt`) syncing today's completion summary via `MethodChannel`.
- **Privacy & Offline Backup**:
  - **4-digit PIN lock**, optional **Biometrics** (`local_auth`), and **Auto-lock on background**.
  - **Auto local weekly backup**, real `.json` file export/share & import (with copy/paste fallback), and **Monthly CSV Report** export.

## Development

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
