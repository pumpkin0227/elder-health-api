import 'dart:async';
import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:elder_app/pages/health_management/gait_report_page.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HealthManagementPage extends StatefulWidget {
  const HealthManagementPage({super.key});

  @override
  _HealthManagementPageState createState() => _HealthManagementPageState();
}

class MealItem {
  final String id;
  final String name;
  final int caloriesPer100g;
  final String category;

  MealItem({
    required this.id,
    required this.name,
    required this.caloriesPer100g,
    required this.category,
  });
}

class MealRecord {
  final String id;
  final String mealType;
  final String foodName;
  final int grams;
  final int calories;
  final DateTime dateTime;

  MealRecord({
    required this.id,
    required this.mealType,
    required this.foodName,
    required this.grams,
    required this.calories,
    required this.dateTime,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'mealType': mealType,
      'foodName': foodName,
      'grams': grams,
      'calories': calories,
      'dateTime': dateTime.toIso8601String(),
    };
  }

  factory MealRecord.fromJson(Map<String, dynamic> json) {
    return MealRecord(
      id: json['id'],
      mealType: json['mealType'],
      foodName: json['foodName'],
      grams: json['grams'],
      calories: json['calories'],
      dateTime: DateTime.parse(json['dateTime']),
    );
  }
}

class _HealthManagementPageState extends State<HealthManagementPage> {
  DateTime _currentDate = DateTime.now();
  DateTime _selectedDate = DateTime.now();

  Map<String, Map<String, dynamic>> _healthData = {};

  int get _currentWater => _getHealthData('water', 500);
  int get _currentSteps => _getHealthData('steps', 900);
  int get _currentSleep => _getHealthData('sleep', 510);

  List<MealRecord> _mealRecords = [];
  bool _isLoadingHistory = false;

  int get _todayCalories {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return _mealRecords
        .where((record) =>
            DateFormat('yyyy-MM-dd').format(record.dateTime) == today)
        .fold(0, (sum, record) => sum + record.calories);
  }

  @override
  void initState() {
    super.initState();
    _loadMealHistory();
  }

  Future<void> _loadMealHistory() async {
    setState(() => _isLoadingHistory = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString('meal_history');
      if (historyJson != null) {
        final List<dynamic> list =
            List.from(_decodeJson(historyJson) as List<dynamic>);
        _mealRecords = list.map((item) => MealRecord.fromJson(item)).toList();
      }
    } catch (e) {
      print('Failed to load meal history: $e');
    }
    setState(() => _isLoadingHistory = false);
  }

  static dynamic _decodeJson(String jsonStr) {
    return json.decode(jsonStr);
  }

  Future<void> _saveMealHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _mealRecords.map((r) => r.toJson()).toList();
      await prefs.setString('meal_history', json.encode(list));
    } catch (e) {
      print('Failed to save meal history: $e');
    }
  }

  void _deleteMealRecord(String recordId) {
    setState(() {
      _mealRecords.removeWhere((r) => r.id == recordId);
    });
    _saveMealHistory();
  }

  String _getMealTypeName(String mealType) {
    switch (mealType) {
      case 'breakfast':
        return '早餐';
      case 'lunch':
        return '午餐';
      case 'dinner':
        return '晚餐';
      default:
        return mealType;
    }
  }

  Color _getCaloriesColor(int calories) {
    if (calories < 300) return Colors.green;
    if (calories < 600) return Colors.orange;
    return Colors.red;
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showCaloriesAnalysisDialog() {
    TextEditingController foodInputController = TextEditingController();
    List<Map<String, dynamic>> analysisResults = [];
    int totalCalories = 0;
    bool isAnalyzing = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('智能热量分析'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 16),
                TextField(
                  controller: foodInputController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText:
                        '请输入今日饮食内容，例如：\n早餐：牛奶200ml，鸡蛋1个\n午餐：米饭100g，鸡胸肉50g',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.all(12),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: isAnalyzing
                      ? null
                      : () async {
                          setState(() => isAnalyzing = true);
                          await Future.delayed(
                              const Duration(milliseconds: 800));
                          analysisResults =
                              _analyzeFoodInput(foodInputController.text);
                          totalCalories = analysisResults.fold(0,
                              (sum, item) => sum + (item['calories'] as int));
                          setState(() => isAnalyzing = false);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4A90E2),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 32, vertical: 12),
                  ),
                  child: isAnalyzing
                      ? const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white)),
                            ),
                            SizedBox(width: 8),
                            Text('分析中...'),
                          ],
                        )
                      : const Text('开始分析'),
                ),
                const SizedBox(height: 16),
                if (analysisResults.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6F0FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          '分析结果',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF4A90E2),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...analysisResults.map((item) => Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: const BoxDecoration(
                                border: Border(
                                    bottom:
                                        BorderSide(color: Color(0xFFCCCCCC))),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item['name'] as String,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        Text(
                                          '份量: ${item['amount']}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF666666),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${item['calories']}卡',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: _getCaloriesColor(
                                          item['calories'] as int),
                                    ),
                                  ),
                                ],
                              ),
                            )),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: const Color(0xFF4A90E2), width: 2),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                '总热量',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 500),
                                transitionBuilder: (Widget child,
                                    Animation<double> animation) {
                                  return ScaleTransition(
                                      scale: animation, child: child);
                                },
                                child: Text(
                                  '$totalCalories 卡',
                                  key: ValueKey<int>(totalCalories),
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: _getCaloriesColor(totalCalories),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      _addQuickCaloriesRecord(totalCalories);
                      Navigator.pop(context);
                      _showSuccessSnackBar('已记录 $totalCalories 卡');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 32, vertical: 12),
                    ),
                    child: const Text('添加到今日记录'),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('关闭'),
            ),
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _analyzeFoodInput(String input) {
    List<Map<String, dynamic>> results = [];

    final Map<String, int> foodCalories = {
      '米饭': 130,
      '白粥': 46,
      '馒头': 221,
      '面条': 130,
      '面包': 250,
      '鸡蛋': 143,
      '牛奶': 60,
      '豆腐': 70,
      '鸡胸肉': 165,
      '瘦牛肉': 125,
      '西红柿': 18,
      '黄瓜': 15,
      '西兰花': 34,
      '菠菜': 23,
      '胡萝卜': 41,
      '苹果': 52,
      '香蕉': 91,
      '橙子': 47,
      '酸奶': 80,
      '坚果': 600,
      '粥': 46,
      '肉': 150,
      '鱼': 120,
      '蔬菜': 25,
      '水果': 50,
      '汤': 30,
      '饺子': 280,
      '包子': 250,
      '油条': 385,
      '豆浆': 30,
      '蛋糕': 340,
      '饼干': 450,
      '薯片': 536,
      '巧克力': 546,
      '披萨': 266,
      '汉堡': 540,
      '炸鸡': 275,
      '沙拉': 150,
    };

    final List<String> lines = input.split('\n');
    for (String line in lines) {
      line = line.trim();
      if (line.isEmpty) continue;

      for (String foodName in foodCalories.keys) {
        if (line.contains(foodName)) {
          RegExp amountRegex = RegExp(r'(\d+)\s*(ml|g|个|杯|碗|份)');
          Match? match = amountRegex.firstMatch(line);
          int amount = match != null ? int.parse(match.group(1)!) : 100;
          String unit = match != null ? match.group(2)! : 'g';

          int baseCalories = foodCalories[foodName]!;
          int calories;

          if (unit == 'ml') {
            calories = (baseCalories * amount / 100).round();
          } else if (unit == '个') {
            calories = baseCalories;
          } else {
            calories = (baseCalories * amount / 100).round();
          }

          results.add({
            'name': foodName,
            'amount': '$amount$unit',
            'calories': calories,
          });
        }
      }
    }

    if (results.isEmpty && input.trim().isNotEmpty) {
      results.add({
        'name': '其他食物',
        'amount': '适量',
        'calories': 200,
      });
    }

    return results;
  }

  void _addQuickCaloriesRecord(int calories) {
    final now = DateTime.now();
    String mealType = 'other';
    if (now.hour < 12) {
      mealType = 'breakfast';
    } else if (now.hour < 18) {
      mealType = 'lunch';
    } else {
      mealType = 'dinner';
    }

    final record = MealRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      mealType: mealType,
      foodName: '快速记录',
      grams: 100,
      calories: calories,
      dateTime: DateTime.now(),
    );

    setState(() {
      _mealRecords.insert(0, record);
    });
    _saveMealHistory();
  }

  void _showWaterInputDialog() {
    TextEditingController controller =
        TextEditingController(text: _currentWater.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('输入饮水量 (ml)'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: '请输入毫升数'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              int? value = int.tryParse(controller.text);
              if (value != null && value >= 0) {
                _saveHealthData('water', value);
              }
              Navigator.pop(context);
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  void _showStepsInputDialog() {
    TextEditingController controller =
        TextEditingController(text: _currentSteps.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('输入步数'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: '请输入步数'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              int? value = int.tryParse(controller.text);
              if (value != null && value >= 0) {
                _saveHealthData('steps', value);
              }
              Navigator.pop(context);
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  void _showSleepPicker() {
    int hours = _currentSleep ~/ 60;
    int minutes = _currentSleep % 60;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('选择睡眠时长'),
        content: Container(
          height: 200,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 80,
                child: CupertinoPicker(
                  itemExtent: 40,
                  scrollController:
                      FixedExtentScrollController(initialItem: hours),
                  onSelectedItemChanged: (index) {
                    hours = index;
                  },
                  children: List.generate(
                      24, (index) => Center(child: Text('$index 小时'))),
                ),
              ),
              const SizedBox(width: 20),
              SizedBox(
                width: 80,
                child: CupertinoPicker(
                  itemExtent: 40,
                  scrollController:
                      FixedExtentScrollController(initialItem: minutes ~/ 15),
                  onSelectedItemChanged: (index) {
                    minutes = index * 15;
                  },
                  children: ['0分', '15分', '30分', '45分']
                      .map((e) => Center(child: Text(e)))
                      .toList(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              _saveHealthData('sleep', hours * 60 + minutes);
              Navigator.pop(context);
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  int _getHealthData(String type, int defaultValue) {
    String dateKey = _formatDate(_selectedDate);
    if (_healthData.containsKey(dateKey) &&
        _healthData[dateKey]!.containsKey(type)) {
      return _healthData[dateKey]![type] as int;
    }
    return defaultValue;
  }

  void _saveHealthData(String type, int value) {
    String dateKey = _formatDate(_selectedDate);
    if (!_healthData.containsKey(dateKey)) {
      _healthData[dateKey] = {};
    }
    _healthData[dateKey]![type] = value;
    setState(() {});
  }

  String _formatDate(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  void _prevMonth() {
    setState(() {
      _currentDate = DateTime(_currentDate.year, _currentDate.month - 1, 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _currentDate = DateTime(_currentDate.year, _currentDate.month + 1, 1);
    });
  }

  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = date;
    });
  }

  List<Widget> _buildCalendarDays() {
    List<Widget> days = [];

    DateTime firstDay = DateTime(_currentDate.year, _currentDate.month, 1);
    int firstWeekday = firstDay.weekday;
    firstWeekday = firstWeekday == 7 ? 0 : firstWeekday;

    DateTime lastDay = DateTime(_currentDate.year, _currentDate.month + 1, 0);
    int daysInMonth = lastDay.day;

    DateTime prevMonthLastDay =
        DateTime(_currentDate.year, _currentDate.month, 0);
    int prevMonthDays = prevMonthLastDay.day;

    for (int i = firstWeekday - 1; i >= 0; i--) {
      int day = prevMonthDays - i;
      days.add(_buildCalendarDay(
        day,
        DateTime(_currentDate.year, _currentDate.month - 1, day),
        isOtherMonth: true,
      ));
    }

    for (int i = 1; i <= daysInMonth; i++) {
      days.add(_buildCalendarDay(
        i,
        DateTime(_currentDate.year, _currentDate.month, i),
      ));
    }

    int remaining = 42 - days.length;
    for (int i = 1; i <= remaining; i++) {
      days.add(_buildCalendarDay(
        i,
        DateTime(_currentDate.year, _currentDate.month + 1, i),
        isOtherMonth: true,
      ));
    }

    return days;
  }

  Widget _buildCalendarDay(int day, DateTime date,
      {bool isOtherMonth = false}) {
    bool isToday = date.year == DateTime.now().year &&
        date.month == DateTime.now().month &&
        date.day == DateTime.now().day;
    bool isSelected = date.year == _selectedDate.year &&
        date.month == _selectedDate.month &&
        date.day == _selectedDate.day;

    return GestureDetector(
      onTap: () => _selectDate(date),
      child: Container(
        height: 40,
        alignment: Alignment.center,
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: isSelected
                ? const Color(0xFF4A90E2)
                : isToday && !isOtherMonth
                    ? const Color(0xFFE6F0FF)
                    : Colors.transparent,
            border: isToday && !isOtherMonth && !isSelected
                ? Border.all(color: const Color(0xFF4A90E2), width: 2)
                : null,
          ),
          child: Text(
            '$day',
            style: TextStyle(
              fontSize: 14,
              color: isOtherMonth
                  ? const Color(0xFFCCCCCC)
                  : isSelected
                      ? Colors.white
                      : const Color(0xFF333333),
              fontWeight:
                  isSelected || isToday ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  String _formatSleepTime(int minutes) {
    int hours = minutes ~/ 60;
    int mins = minutes % 60;
    return '${hours}:${mins.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('健康管理'),
        centerTitle: true,
        backgroundColor: const Color(0xFF4A90E2),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 32),
                const Text(
                  '时刻关注身体',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF333333),
                  ),
                ),
                const SizedBox(height: 32),
                _buildHealthDataCard(),
                const SizedBox(height: 24),
                _buildGaitReportCard(),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHealthDataCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 4,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Color(0xFFE6F0FF),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '健康数据',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4A90E2),
                  ),
                ),
                Row(
                  children: [
                    Text(
                      DateFormat('yyyy年MM月').format(_selectedDate),
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF666666),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _buildCalendar(),
                const SizedBox(height: 20),
                _buildHealthTipsCard(),
                const SizedBox(height: 20),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  children: [
                    _buildWaterCard(),
                    _buildStepsCard(),
                    _buildSleepCard(),
                    _buildCaloriesCard(),
                  ],
                ),
                const SizedBox(height: 20),
                _buildMealHistoryCard(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7FA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left, color: Color(0xFF4A90E2)),
                onPressed: _prevMonth,
                splashRadius: 20,
              ),
              Text(
                DateFormat('yyyy年MM月').format(_currentDate),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right, color: Color(0xFF4A90E2)),
                onPressed: _nextMonth,
                splashRadius: 20,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: ['一', '二', '三', '四', '五', '六', '日']
                .map((day) => Text(
                      day,
                      style: const TextStyle(
                          fontSize: 14, color: Color(0xFF666666)),
                    ))
                .toList(),
          ),
          const SizedBox(height: 8),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 7,
            childAspectRatio: 1,
            children: _buildCalendarDays(),
          ),
        ],
      ),
    );
  }

  Widget _buildWaterCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7FA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.water, size: 20, color: Color(0xFF4A90E2)),
                  SizedBox(width: 8),
                  Text(
                    '喝水',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF666666),
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () {
                  _saveHealthData('water', _currentWater + 100);
                },
                onLongPress: _showWaterInputDialog,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFF4A90E2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.add,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${_currentWater} ml',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7FA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.directions_walk,
                      size: 20, color: Color(0xFFF5A623)),
                  SizedBox(width: 8),
                  Text(
                    '步数',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF666666),
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: _showStepsInputDialog,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5A623),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.edit,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${NumberFormat.decimalPattern().format(_currentSteps)} 步',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSleepCard() {
    return GestureDetector(
      onTap: _showSleepPicker,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F7FA),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Icon(Icons.bed, size: 20, color: Color(0xFF9013FE)),
                SizedBox(width: 8),
                Text(
                  '睡眠',
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF666666),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  _formatSleepTime(_currentSleep),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF333333),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_drop_down, color: Color(0xFF999999)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCaloriesCard() {
    return GestureDetector(
      onTap: _showCaloriesAnalysisDialog,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F7FA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFF6B6B), width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Icon(Icons.local_fire_department,
                    size: 20, color: Color(0xFFFF6B6B)),
                SizedBox(width: 8),
                Text(
                  '热量',
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF666666),
                  ),
                ),
                Spacer(),
                Icon(Icons.arrow_forward_ios,
                    size: 16, color: Color(0xFF999999)),
              ],
            ),
            const SizedBox(height: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                '${NumberFormat.decimalPattern().format(_todayCalories)} 卡',
                key: ValueKey<int>(_todayCalories),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _getCaloriesColor(_todayCalories),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _todayCalories < 1500
                  ? '热量摄入偏低'
                  : _todayCalories > 2000
                      ? '热量摄入偏高'
                      : '热量摄入正常',
              style: TextStyle(
                fontSize: 12,
                color: _todayCalories < 1500 || _todayCalories > 2000
                    ? Colors.orange
                    : Colors.green,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '点击查看详情',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF4A90E2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMealHistoryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7FA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.history, size: 20, color: Color(0xFF4A90E2)),
              SizedBox(width: 8),
              Text(
                '历史记录',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _isLoadingHistory
              ? const Center(child: CircularProgressIndicator())
              : _mealRecords.isEmpty
                  ? const Center(
                      child: Text('暂无饮食记录'),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount:
                          _mealRecords.length > 10 ? 10 : _mealRecords.length,
                      itemBuilder: (context, index) {
                        final record = _mealRecords[index];
                        return _buildHistoryItem(record);
                      },
                    ),
        ],
      ),
    );
  }

  Widget _buildHistoryItem(MealRecord record) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: record.mealType == 'breakfast'
                  ? Colors.orange
                  : record.mealType == 'lunch'
                      ? Colors.yellow[700]
                      : Colors.blue,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_getMealTypeName(record.mealType)}: ${record.foodName}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF333333),
                  ),
                ),
                Text(
                  '${record.grams}g · ${record.calories}卡 · ${DateFormat('MM-dd HH:mm').format(record.dateTime)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF666666),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete, size: 18, color: Colors.grey),
            onPressed: () => _deleteMealRecord(record.id),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthTipsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F0FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF4A90E2).withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(
                Icons.health_and_safety,
                size: 20,
                color: Color(0xFF4A90E2),
              ),
              SizedBox(width: 8),
              Text(
                '健康建议',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Column(
            children: const [
              _HealthTipItem(
                icon: Icons.water,
                color: Color(0xFF4A90E2),
                tip: '每日推荐饮水: 1500-2000ml',
              ),
              _HealthTipItem(
                icon: Icons.directions_walk,
                color: Color(0xFFF5A623),
                tip: '每日推荐步数: 8000-10000步',
              ),
              _HealthTipItem(
                icon: Icons.bed,
                color: Color(0xFF9013FE),
                tip: '每日推荐睡眠: 7-9小时',
              ),
              _HealthTipItem(
                icon: Icons.local_fire_department,
                color: Color(0xFFFF6B6B),
                tip: '每日推荐热量摄入: 1500-2000卡',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGaitReportCard() {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const GaitReportPage()),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 4,
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Color(0xFFE6F0FF),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '步态分析报告',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4A90E2),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: Color(0xFF666666),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F7FA),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        const CircleAvatar(
                          radius: 40,
                          backgroundColor: Color(0xFFF5A623),
                          child: Icon(
                            Icons.directions_walk,
                            size: 40,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          '查看历史步态分析记录',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF333333),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          '包括步幅、步频、步宽等关键参数',
                          style: TextStyle(
                            fontSize: 14,
                            color: Color(0xFF666666),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HealthTipItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tip;

  const _HealthTipItem({
    required this.icon,
    required this.color,
    required this.tip,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 12),
          Text(
            tip,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF666666),
            ),
          ),
        ],
      ),
    );
  }
}
