import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class NumberSortPage extends StatefulWidget {
  const NumberSortPage({super.key});

  @override
  State<NumberSortPage> createState() => _NumberSortPageState();
}

class _NumberSortPageState extends State<NumberSortPage> {
  List<double> _numbers = [];
  List<double?> _slots = [];
  int _score = 0;
  int _level = 1;
  int _numberCount = 3;
  bool _isCompleted = false;

  @override
  void initState() {
    super.initState();
    _initGame();
  }

  void _initGame() {
    _numbers = [];
    _slots = List.filled(_numberCount, null);
    _isCompleted = false;

    final random = Random();
    for (int i = 0; i < _numberCount; i++) {
      double num;
      if (_level == 1) {
        // 生成1-9的整数，确保不重复
        do {
          num = (random.nextInt(9) + 1).toDouble();
        } while (_numbers.contains(num));
      } else {
        // 生成0.1-9.9的小数，保留一位小数
        do {
          num = (random.nextInt(99) + 1) / 10.0;
        } while (_numbers.contains(num));
      }
      _numbers.add(num);
    }
    setState(() {});
  }

  void _onNumberDrag(int index) {
    HapticFeedback.lightImpact();
  }

  void _onNumberDropped(int numberIndex, int slotIndex) {
    HapticFeedback.heavyImpact();
    setState(() {
      if (_slots[slotIndex] == null) {
        _slots[slotIndex] = _numbers[numberIndex];
        _numbers.removeAt(numberIndex);
      }
      _checkCompletion();
    });
  }

  void _onSlotTap(int slotIndex) {
    if (_slots[slotIndex] != null && !_isCompleted) {
      HapticFeedback.lightImpact();
      setState(() {
        _numbers.add(_slots[slotIndex]!);
        _slots[slotIndex] = null;
      });
    }
  }

  void _checkCompletion() {
    if (_slots.every((slot) => slot != null)) {
      final sorted = List.from(_slots)..sort();
      final isCorrect = _slots.every((slot) => slot != null) &&
          List.generate(_slots.length, (i) => sorted[i])
              .every((e) => _slots.contains(e));

      if (isCorrect) {
        setState(() {
          _score += _level * 10;
          _isCompleted = true;
        });
        HapticFeedback.heavyImpact();
        _showSuccessDialog();
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text(
          '恭喜完成！',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.celebration,
              size: 64,
              color: Colors.amber,
            ),
            const SizedBox(height: 16),
            Text(
              '得分: $_score',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _isCompleted = false;
                _initGame();
              });
            },
            child: const Text(
              '下一题',
              style: TextStyle(fontSize: 20),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('数字排序'),
        centerTitle: true,
        backgroundColor: const Color(0xFFF5A623),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildScoreCard('得分', _score.toString()),
                  _buildScoreCard('关卡', _level.toString()),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              '请将数字按从小到大的顺序放入空槽',
              style: TextStyle(fontSize: 20, color: Color(0xFF666666)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Container(
              height: 100,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _numbers.length,
                itemBuilder: (context, index) {
                  return _buildNumberCard(index);
                },
              ),
            ),
            const SizedBox(height: 32),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    const Text(
                      '目标槽位（从小到大）',
                      style: TextStyle(fontSize: 18, color: Color(0xFF666666)),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: GridView.builder(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                        ),
                        itemCount: _slots.length,
                        itemBuilder: (context, index) {
                          return _buildSlot(index);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildDifficultyButton('初阶', () {
                    setState(() {
                      _level = 1;
                      _numberCount = 3;
                      _score = 0;
                      _initGame();
                    });
                  }),
                  _buildDifficultyButton('进阶', () {
                    setState(() {
                      _level = 2;
                      _numberCount = 6;
                      _score = 0;
                      _initGame();
                    });
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              color: Color(0xFF666666),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFFF5A623),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNumberCard(int index) {
    return Draggable<double>(
      data: _numbers[index],
      onDragStarted: () => _onNumberDrag(index),
      feedback: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: const Color(0xFFF5A623),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF5A623).withOpacity(0.3),
              spreadRadius: 2,
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            _numbers[index].toStringAsFixed(1),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
      child: Container(
        width: 80,
        height: 80,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF5A623),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF5A623).withOpacity(0.3),
              spreadRadius: 2,
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            _numbers[index].toStringAsFixed(1),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSlot(int index) {
    return DragTarget<double>(
      onAccept: (data) => _onNumberDropped(_numbers.indexOf(data), index),
      builder: (context, candidateData, rejectedData) {
        return GestureDetector(
          onTap: () => _onSlotTap(index),
          child: Container(
            decoration: BoxDecoration(
              color: _slots[index] != null
                  ? const Color(0xFF4CAF50)
                  : Colors.grey[300],
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: candidateData.isNotEmpty
                    ? const Color(0xFFF5A623)
                    : Colors.transparent,
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: (_slots[index] != null
                          ? const Color(0xFF4CAF50)
                          : Colors.grey[300])!
                      .withOpacity(0.3),
                  spreadRadius: 2,
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: _slots[index] != null
                ? Center(
                    child: Text(
                      _slots[index]!.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  )
                : const Center(
                    child: Icon(
                      Icons.add,
                      size: 32,
                      color: Colors.grey,
                    ),
                  ),
          ),
        );
      },
    );
  }

  Widget _buildDifficultyButton(String label, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFF5A623),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 18, color: Colors.white),
      ),
    );
  }
}
