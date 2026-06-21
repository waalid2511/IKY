import 'package:flutter/material.dart';

class WorkoutData {
  static final List<String> days = ["Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu", "Minggu"];
  
  static final Map<String, String> jadwal = {
    "Senin": "Push Day (Chest, Shoulders, Triceps) 💪",
    "Selasa": "Pull Day (Back, Biceps) 🏋️‍♂️",
    "Rabu": "Leg Day (Quads, Hamstrings, Calves) 🦵",
    "Kamis": "Core & Abs 🔥",
    "Jumat": "Full Body Workout 💥",
    "Sabtu": "Cardio & Fat Loss 🏃‍♂️",
    "Minggu": "Active Rest & Recovery 🧘",
  };

  static final Map<String, List<Map<String, dynamic>>> defaultTasksPerDay = {
    "Senin": [
      {"name": "Push Up", "target": "3 Set x 12 Reps", "calories": 45, "done": false, "icon": Icons.fitness_center},
      {"name": "Dumbbell Press", "target": "3 Set x 10 Reps", "calories": 50, "done": false, "icon": Icons.fitness_center},
      {"name": "Triceps Dip", "target": "3 Set x 12 Reps", "calories": 40, "done": false, "icon": Icons.fitness_center},
    ],
    "Selasa": [
      {"name": "Pull Up", "target": "3 Set x 8 Reps", "calories": 60, "done": false, "icon": Icons.fitness_center},
      {"name": "Dumbbell Row", "target": "3 Set x 12 Reps", "calories": 55, "done": false, "icon": Icons.fitness_center},
      {"name": "Bicep Curl", "target": "3 Set x 15 Reps", "calories": 30, "done": false, "icon": Icons.fitness_center},
    ],
    "Rabu": [
      {"name": "Squat", "target": "4 Set x 15 Reps", "calories": 80, "done": false, "icon": Icons.fitness_center},
      {"name": "Lunges", "target": "3 Set x 12 Reps", "calories": 60, "done": false, "icon": Icons.fitness_center},
      {"name": "Calf Raise", "target": "3 Set x 20 Reps", "calories": 25, "done": false, "icon": Icons.fitness_center},
    ],
    "Kamis": [
      {"name": "Plank", "target": "3 Set x 60 Detik", "calories": 30, "done": false, "icon": Icons.timer},
      {"name": "Crunches", "target": "3 Set x 20 Reps", "calories": 40, "done": false, "icon": Icons.accessibility_new},
      {"name": "Leg Raise", "target": "3 Set x 15 Reps", "calories": 35, "done": false, "icon": Icons.accessibility_new},
    ],
    "Jumat": [
      {"name": "Burpees", "target": "3 Set x 10 Reps", "calories": 90, "done": false, "icon": Icons.directions_run},
      {"name": "Jumping Jacks", "target": "3 Set x 30 Detik", "calories": 50, "done": false, "icon": Icons.directions_run},
      {"name": "Mountain Climber", "target": "3 Set x 20 Reps", "calories": 65, "done": false, "icon": Icons.directions_run},
    ],
    "Sabtu": [
      {"name": "Jogging", "target": "30 Menit", "calories": 250, "done": false, "icon": Icons.directions_run},
      {"name": "High Knees", "target": "3 Set x 40 Detik", "calories": 70, "done": false, "icon": Icons.directions_run},
      {"name": "Bicycle Crunches", "target": "3 Set x 20 Reps", "calories": 50, "done": false, "icon": Icons.accessibility_new},
    ],
    "Minggu": [
      {"name": "Stretching", "target": "15 Menit", "calories": 20, "done": false, "icon": Icons.self_improvement},
      {"name": "Yoga", "target": "20 Menit", "calories": 40, "done": false, "icon": Icons.self_improvement},
    ],
  };

  // Helper untuk format tanggal (YYYY-MM-DD)
  static String getTodayDateString() {
    final now = DateTime.now();
    return "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }
}
