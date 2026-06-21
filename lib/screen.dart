import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fl_chart/fl_chart.dart';
import 'workout_data.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  String selectedDay = "Senin";
  List<Map<String, dynamic>> currentTasks = [];
  
  // Fitur Baru: Progress & Gamifikasi
  int currentStreak = 0;
  int totalCaloriesBurnedToday = 0;
  List<Map<String, dynamic>> workoutHistory = []; // Simpan history

  @override
  void initState() {
    super.initState();
    _setDefaultDay();
    _loadData();
  }

  void _setDefaultDay() {
    int weekday = DateTime.now().weekday; // 1 = Monday, 7 = Sunday
    selectedDay = WorkoutData.days[weekday - 1];
    _copyTasksFromDefault(selectedDay);
  }

  void _copyTasksFromDefault(String day) {
    currentTasks = WorkoutData.defaultTasksPerDay[day]!.map((task) => Map<String, dynamic>.from(task)).toList();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Load Streak
    final lastActiveDate = prefs.getString('lastActiveDate');
    final today = WorkoutData.getTodayDateString();
    int savedStreak = prefs.getInt('streak') ?? 0;

    if (lastActiveDate != null) {
      final lastDate = DateTime.parse(lastActiveDate);
      final currentDate = DateTime.parse(today);
      final difference = currentDate.difference(lastDate).inDays;

      if (difference == 1) {
        // Lanjut streak
      } else if (difference > 1) {
        savedStreak = 0; // Streak putus
      }
    }
    
    // Load History
    final String? historyJson = prefs.getString('workoutHistory');
    if (historyJson != null) {
      workoutHistory = List<Map<String, dynamic>>.from(json.decode(historyJson));
    }

    setState(() {
      currentStreak = savedStreak;
    });

    await _loadTasksForDay(selectedDay);
    _calculateTodayCalories();
  }

  Future<void> _loadTasksForDay(String day) async {
    final prefs = await SharedPreferences.getInstance();
    
    // 1. Load Custom Routine if exists
    final String? customRoutineJson = prefs.getString('custom_routine_$day');
    if (customRoutineJson != null) {
      final List<dynamic> loaded = json.decode(customRoutineJson);
      currentTasks = loaded.map((t) {
        return {
          "name": t["name"],
          "target": t["target"],
          "calories": t["calories"],
          "done": false,
          "icon": Icons.fitness_center, // Default icon
        };
      }).toList();
    } else {
      _copyTasksFromDefault(day);
    }

    // 2. Load today's progress for this routine
    final String? tasksJson = prefs.getString('tasks_${WorkoutData.getTodayDateString()}_$day');
    if (tasksJson != null) {
      final List<dynamic> decoded = json.decode(tasksJson);
      setState(() {
        for (int i = 0; i < currentTasks.length; i++) {
          if (i < decoded.length) {
            currentTasks[i]["done"] = decoded[i]["done"] ?? false;
          }
        }
      });
    } else {
      setState(() {});
    }
    _calculateTodayCalories();
  }

  Future<void> _saveCustomRoutine(String day) async {
    final prefs = await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> toSave = currentTasks.map((t) {
      return {
        "name": t["name"],
        "target": t["target"],
        "calories": t["calories"],
      };
    }).toList();
    await prefs.setString('custom_routine_$day', json.encode(toSave));
  }

  Future<void> _saveDataForDay(String day) async {
    final prefs = await SharedPreferences.getInstance();
    
    // Save minimal data untuk progress hari ini
    final List<Map<String, dynamic>> toSave = currentTasks.map((t) => {"done": t["done"]}).toList();
    await prefs.setString('tasks_${WorkoutData.getTodayDateString()}_$day', json.encode(toSave));
    
    // Update kalori harian di history
    _updateHistoryForToday();
  }

  void _calculateTodayCalories() {
    int calories = 0;
    for (var task in currentTasks) {
      if (task["done"] == true) {
        calories += (task["calories"] as int);
      }
    }
    setState(() {
      totalCaloriesBurnedToday = calories;
    });
  }

  Future<void> _updateHistoryForToday() async {
    final prefs = await SharedPreferences.getInstance();
    final today = WorkoutData.getTodayDateString();
    
    _calculateTodayCalories();

    int existingIndex = workoutHistory.indexWhere((h) => h['date'] == today);
    if (existingIndex >= 0) {
      workoutHistory[existingIndex]['calories'] = totalCaloriesBurnedToday;
      workoutHistory[existingIndex]['tasks_completed'] = _completedTasks;
    } else {
      workoutHistory.add({
        'date': today,
        'calories': totalCaloriesBurnedToday,
        'tasks_completed': _completedTasks,
      });
    }

    await prefs.setString('workoutHistory', json.encode(workoutHistory));
    
    // Update streak jika ada latihan yg selesai hari ini
    if (_completedTasks > 0) {
      final lastActiveDate = prefs.getString('lastActiveDate');
      if (lastActiveDate != today) {
        int newStreak = currentStreak;
        if (lastActiveDate == null) {
          newStreak = 1;
        } else {
          final lastDate = DateTime.parse(lastActiveDate);
          final currentDate = DateTime.parse(today);
          if (currentDate.difference(lastDate).inDays == 1) {
            newStreak += 1;
          } else if (currentDate.difference(lastDate).inDays > 1) {
            newStreak = 1;
          }
        }
        await prefs.setString('lastActiveDate', today);
        await prefs.setInt('streak', newStreak);
        setState(() {
          currentStreak = newStreak;
        });
      }
    }
  }

  void _showRestTimer(BuildContext context) {
    int timeLeft = 30; // 30 detik istirahat
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setStateTimer) {
            Timer? timer;
            if (timeLeft == 30) {
              timer = Timer.periodic(const Duration(seconds: 1), (t) {
                if (timeLeft > 0) {
                  setStateTimer(() => timeLeft--);
                } else {
                  t.cancel();
                  if (Navigator.canPop(context)) Navigator.pop(context);
                }
              });
            }
            return AlertDialog(
              backgroundColor: const Color(0xFF1E1E1E),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text("Waktu Istirahat", textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF00E5FF))),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.timer, size: 60, color: Color(0xFF39FF14)),
                  const SizedBox(height: 20),
                  Text(
                    "00:${timeLeft.toString().padLeft(2, '0')}",
                    style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                  const Text("Tarik napas dalam-dalam...", style: TextStyle(color: Colors.white70)),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    timer?.cancel();
                    Navigator.pop(context);
                  },
                  child: const Text("Skip", style: TextStyle(color: Colors.white54)),
                )
              ],
            );
          },
        );
      },
    );
  }

  void _showVideoTutorial(Map<String, dynamic> task) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 20),
              Text("Tutorial: ${task["name"]}", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF00E5FF))),
              const SizedBox(height: 20),
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(16),
                  image: const DecorationImage(
                    image: NetworkImage("https://images.unsplash.com/photo-1571019614242-c5c5dee9f50b?q=80&w=1000&auto=format&fit=crop"), // Placeholder dummy
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(Colors.black54, BlendMode.darken),
                  ),
                ),
                child: const Center(
                  child: Icon(Icons.play_circle_fill, size: 60, color: Colors.white70),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                "Fokus pada form dan pernapasan. Lakukan ${task["target"]} dengan perlahan dan kontrol penuh.",
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: Colors.white70),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  void _showTaskDialog({int? index}) {
    final isEdit = index != null;
    final nameCtrl = TextEditingController(text: isEdit ? currentTasks[index]["name"] : "");
    final targetCtrl = TextEditingController(text: isEdit ? currentTasks[index]["target"] : "");
    final caloriesCtrl = TextEditingController(text: isEdit ? currentTasks[index]["calories"].toString() : "");

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          title: Text(isEdit ? "Edit Latihan" : "Tambah Latihan", style: const TextStyle(color: Color(0xFF00E5FF))),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: "Nama Latihan", labelStyle: TextStyle(color: Colors.white54)),
              ),
              TextField(
                controller: targetCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: "Target (e.g. 3 Set x 10)", labelStyle: TextStyle(color: Colors.white54)),
              ),
              TextField(
                controller: caloriesCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: "Kalori Terbakar", labelStyle: TextStyle(color: Colors.white54)),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal", style: TextStyle(color: Colors.white54))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF39FF14), foregroundColor: Colors.black),
              onPressed: () {
                if (nameCtrl.text.isEmpty) return;
                setState(() {
                  final newTask = {
                    "name": nameCtrl.text,
                    "target": targetCtrl.text,
                    "calories": int.tryParse(caloriesCtrl.text) ?? 0,
                    "done": isEdit ? currentTasks[index]["done"] : false,
                    "icon": Icons.fitness_center,
                  };
                  if (isEdit) {
                    currentTasks[index] = newTask;
                  } else {
                    currentTasks.add(newTask);
                  }
                });
                _saveCustomRoutine(selectedDay);
                _saveDataForDay(selectedDay);
                Navigator.pop(context);
              },
              child: const Text("Simpan"),
            ),
          ],
        );
      }
    );
  }

  void _deleteTask(int index) {
    setState(() {
      currentTasks.removeAt(index);
    });
    _saveCustomRoutine(selectedDay);
    _saveDataForDay(selectedDay);
  }

  void _toggleTask(int index) {
    bool isDone = !currentTasks[index]["done"];
    setState(() {
      currentTasks[index]["done"] = isDone;
    });
    _saveDataForDay(selectedDay);
    
    // Tampilkan timer istirahat jika baru saja diselesaikan
    if (isDone) {
      _showRestTimer(context);
    }
  }

  void _changeDay(String day) async {
    if (day == selectedDay) return;
    await _saveDataForDay(selectedDay);
    setState(() {
      selectedDay = day;
    });
    await _loadTasksForDay(day);
  }

  int get _completedTasks => currentTasks.where((t) => t["done"] == true).length;
  double get _progress => currentTasks.isEmpty ? 0 : _completedTasks / currentTasks.length;

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      _buildHomePage(),
      _buildTaskListPage(),
      _buildProgressPage(),
      _buildHistoryPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'WorkoutMini',
          style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF39FF14), fontSize: 22, letterSpacing: 1),
        ),
        centerTitle: true,
      ),
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.fitness_center), label: 'Workout'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Progress'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Riwayat'),
        ],
      ),
      floatingActionButton: _currentIndex == 1 ? FloatingActionButton(
        backgroundColor: const Color(0xFF00E5FF),
        onPressed: () => _showTaskDialog(),
        child: const Icon(Icons.add, color: Colors.black),
      ) : null,
    );
  }

  // --- 1. HOME PAGE ---
  Widget _buildHomePage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Halo, Champion! 🏆",
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
              if (currentStreak > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.orange, width: 1),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.local_fire_department, color: Colors.orange, size: 20),
                      const SizedBox(width: 4),
                      Text("$currentStreak Hari", style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF39FF14), Color(0xFF00E5FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(color: const Color(0xFF39FF14).withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4)),
              ]
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Progress Hari Ini",
                      style: TextStyle(color: Colors.black87, fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "$_completedTasks / ${currentTasks.length} Selesai",
                      style: const TextStyle(color: Colors.black, fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.local_fire_department, color: Colors.redAccent, size: 20),
                        Text(
                          " $totalCaloriesBurnedToday kcal",
                          style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
                        ),
                      ],
                    )
                  ],
                ),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 60,
                      height: 60,
                      child: CircularProgressIndicator(
                        value: _progress,
                        backgroundColor: Colors.black12,
                        color: Colors.black,
                        strokeWidth: 6,
                      ),
                    ),
                    Text("${(_progress * 100).toInt()}%", style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                  ],
                )
              ],
            ),
          ),
          const SizedBox(height: 30),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Jadwal Latihan",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              DropdownButton<String>(
                value: selectedDay,
                dropdownColor: const Color(0xFF1E1E1E),
                underline: const SizedBox(),
                icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF00E5FF)),
                style: const TextStyle(color: Color(0xFF00E5FF), fontSize: 16, fontWeight: FontWeight.bold),
                items: WorkoutData.days.map((String day) {
                  return DropdownMenuItem<String>(
                    value: day,
                    child: Text(day),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    _changeDay(newValue);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white12),
            ),
            child: Text(
              "${WorkoutData.jadwal[selectedDay]}",
              style: const TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 20),
          const Text("Preview Tugas:", style: TextStyle(fontSize: 16, color: Colors.white54)),
          const SizedBox(height: 10),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: currentTasks.length > 3 ? 3 : currentTasks.length, // Preview max 3
            itemBuilder: (context, index) {
              return Card(
                color: const Color(0xFF2A2A2A),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: Icon(currentTasks[index]["icon"], color: const Color(0xFF00E5FF)),
                  title: Text(currentTasks[index]["name"], style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text("${currentTasks[index]["target"]} • ${currentTasks[index]["calories"]} kcal", style: const TextStyle(fontSize: 12)),
                  trailing: currentTasks[index]["done"]
                      ? const Icon(Icons.check_circle, color: Color(0xFF39FF14))
                      : const Icon(Icons.circle_outlined, color: Colors.white54),
                ),
              );
            },
          )
        ],
      ),
    );
  }

  // --- 2. TASK LIST PAGE ---
  Widget _buildTaskListPage() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Workout Hari Ini",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF00E5FF).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  selectedDay,
                  style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: currentTasks.length,
              itemBuilder: (context, index) {
                final task = currentTasks[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  color: const Color(0xFF2A2A2A),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: GestureDetector(
                      onTap: () => _showVideoTutorial(task),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E1E1E),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF00E5FF).withValues(alpha: 0.5)),
                        ),
                        child: const Icon(Icons.play_arrow, color: Color(0xFF00E5FF)),
                      ),
                    ),
                    title: Text(
                      task["name"],
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        decoration: task["done"] ? TextDecoration.lineThrough : null,
                        color: task["done"] ? Colors.white54 : Colors.white,
                      ),
                    ),
                    subtitle: Text("${task["target"]}\n🔥 ${task["calories"]} kcal", style: const TextStyle(color: Colors.white70)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: task["done"] ? const Color(0xFF1E1E1E) : const Color(0xFF39FF14),
                            foregroundColor: task["done"] ? const Color(0xFF39FF14) : Colors.black,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          onPressed: () => _toggleTask(index),
                          child: Text(task["done"] ? "Batal" : "Selesai"),
                        ),
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert, color: Colors.white54),
                          color: const Color(0xFF1E1E1E),
                          onSelected: (value) {
                            if (value == 'edit') _showTaskDialog(index: index);
                            if (value == 'delete') _deleteTask(index);
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(value: 'edit', child: Text("Edit", style: TextStyle(color: Colors.white))),
                            const PopupMenuItem(value: 'delete', child: Text("Hapus", style: TextStyle(color: Colors.redAccent))),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- 3. PROGRESS PAGE ---
  Widget _buildProgressPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Statistik Harian", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          LinearProgressIndicator(
            value: _progress,
            minHeight: 20,
            backgroundColor: const Color(0xFF2A2A2A),
            color: const Color(0xFF39FF14),
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(height: 12),
          Text(
            "${(_progress * 100).toInt()}% tugas selesai hari ini",
            style: const TextStyle(fontSize: 16, color: Color(0xFF39FF14), fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 30),

          // Grafik Mingguan
          const Text("Grafik Kalori Mingguan", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Container(
            height: 250,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF2A2A2A),
              borderRadius: BorderRadius.circular(16),
            ),
            child: _buildChart(),
          ),

          const SizedBox(height: 30),
          const Text("Achievements", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildBadge("First Blood", Icons.water_drop, workoutHistory.isNotEmpty),
              _buildBadge("3 Day Streak", Icons.local_fire_department, currentStreak >= 3),
              _buildBadge("10 Workouts", Icons.emoji_events, workoutHistory.length >= 10),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildChart() {
    // Generate dummy data based on history for last 7 days
    List<BarChartGroupData> barGroups = [];
    final today = DateTime.now();
    
    for (int i = 6; i >= 0; i--) {
      final date = today.subtract(Duration(days: i));
      final dateString = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
      
      int calories = 0;
      final historyEntry = workoutHistory.firstWhere((h) => h['date'] == dateString, orElse: () => {});
      if (historyEntry.isNotEmpty && historyEntry['calories'] != null) {
        calories = historyEntry['calories'];
      }

      barGroups.add(
        BarChartGroupData(
          x: 6 - i,
          barRods: [
            BarChartRodData(
              toY: calories.toDouble(),
              color: const Color(0xFF00E5FF),
              width: 16,
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        )
      );
    }

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: 500, // Max kalori asumsikan 500
        barTouchData: BarTouchData(enabled: false),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final date = today.subtract(Duration(days: 6 - value.toInt()));
                final days = ["Sen", "Sel", "Rab", "Kam", "Jum", "Sab", "Min"];
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(days[date.weekday - 1], style: const TextStyle(color: Colors.white54, fontSize: 12)),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 100,
          getDrawingHorizontalLine: (value) {
            return FlLine(color: Colors.white12, strokeWidth: 1);
          },
        ),
        borderData: FlBorderData(show: false),
        barGroups: barGroups,
      ),
    );
  }

  Widget _buildBadge(String title, IconData icon, bool isUnlocked) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isUnlocked ? const Color(0xFF39FF14).withValues(alpha: 0.2) : Colors.white12,
            shape: BoxShape.circle,
            border: Border.all(color: isUnlocked ? const Color(0xFF39FF14) : Colors.transparent, width: 2),
          ),
          child: Icon(icon, color: isUnlocked ? const Color(0xFF39FF14) : Colors.white24, size: 30),
        ),
        const SizedBox(height: 8),
        Text(title, style: TextStyle(color: isUnlocked ? Colors.white : Colors.white54, fontSize: 12, fontWeight: FontWeight.bold)),
      ],
    );
  }

  // --- 4. HISTORY PAGE ---
  Widget _buildHistoryPage() {
    // Reverse agar yang terbaru di atas
    final reversedHistory = List.from(workoutHistory.reversed);
    
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Riwayat Workout", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Expanded(
            child: reversedHistory.isEmpty
                ? const Center(child: Text("Belum ada riwayat workout.", style: TextStyle(color: Colors.white54)))
                : ListView.builder(
                    itemCount: reversedHistory.length,
                    itemBuilder: (context, index) {
                      final item = reversedHistory[index];
                      return Card(
                        color: const Color(0xFF2A2A2A),
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFF1E1E1E),
                            child: Icon(Icons.calendar_today, color: Color(0xFF00E5FF), size: 18),
                          ),
                          title: Text("Tanggal: ${item['date']}", style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text("${item['tasks_completed']} Latihan Diselesaikan", style: const TextStyle(color: Colors.white70)),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text("Kalori", style: TextStyle(fontSize: 10, color: Colors.white54)),
                              Text(
                                "${item['calories']}🔥",
                                style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
