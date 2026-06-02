import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class VegetableSearchPage extends StatelessWidget {
  const VegetableSearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('蔬菜在哪里'),
        centerTitle: true,
        backgroundColor: const Color(0xFF4CAF50),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: const SafeArea(
        child: _VegetableSearchGame(),
      ),
    );
  }
}

class _VegetableSearchGame extends StatefulWidget {
  const _VegetableSearchGame();

  @override
  State<_VegetableSearchGame> createState() => _VegetableSearchGameState();
}

class _VegetableSearchGameState extends State<_VegetableSearchGame> {
  final List<Map<String, dynamic>> _allVegetables = [
    {'name': '苹果', 'emoji': '🍎', 'isTarget': false},
    {'name': '胡萝卜', 'emoji': '🥕', 'isTarget': true},
    {'name': '香蕉', 'emoji': '🍌', 'isTarget': false},
    {'name': '西红柿', 'emoji': '🍅', 'isTarget': false},
    {'name': '葡萄', 'emoji': '🍇', 'isTarget': false},
    {'name': '橙子', 'emoji': '🍊', 'isTarget': false},
  ];

  late List<Map<String, dynamic>> _gameVegetables;
  int _score = 0;
  int _correctClicks = 0;
  int _totalClicks = 0;
  int _timeLeft = 30;
  bool _isPlaying = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _initGame();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _initGame() {
    if (_allVegetables.isEmpty) {
      _gameVegetables = [];
    } else {
      _gameVegetables =
          _allVegetables.map((veg) => Map<String, dynamic>.from(veg)).toList();
    }
    _score = 0;
    _correctClicks = 0;
    _totalClicks = 0;
    _timeLeft = 30;
    _isPlaying = false;
  }

  void _startGame() {
    setState(() {
      _isPlaying = true;
      _score = 0;
      _correctClicks = 0;
      _totalClicks = 0;
      _timeLeft = 30;
    });
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _timeLeft--;
      });
      if (_timeLeft <= 0) {
        _endGame();
      }
    });
  }

  void _onVegetableTap(int index) {
    if (!_isPlaying) return;
    if (index < 0 || index >= _gameVegetables.length) return;

    HapticFeedback.lightImpact();
    setState(() {
      _totalClicks++;
    });

    if (_gameVegetables[index]['isTarget']) {
      HapticFeedback.heavyImpact();
      setState(() {
        _score += 10;
        _correctClicks++;
        _gameVegetables[index]['isFound'] = true;
      });
    } else {
      setState(() {
        _score = _score - 5 < 0 ? 0 : _score - 5;
      });
    }
  }

  void _endGame() {
    _timer?.cancel();
    setState(() {
      _isPlaying = false;
    });
    _showCompletionDialog();
  }

  void _showCompletionDialog() {
    final accuracy =
        _totalClicks > 0 ? (_correctClicks / _totalClicks * 100).round() : 0;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text(
          '游戏结束',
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
            const SizedBox(height: 8),
            Text(
              '正确点击: $_correctClicks',
              style: const TextStyle(fontSize: 20),
            ),
            const SizedBox(height: 8),
            Text(
              '正确率: $accuracy%',
              style: const TextStyle(fontSize: 20),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _initGame();
              _startGame();
            },
            child: const Text(
              '再玩一次',
              style: TextStyle(fontSize: 20),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              '返回',
              style: TextStyle(fontSize: 20),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildScoreCard('得分', _score.toString()),
              _buildScoreCard('时间', '$_timeLeft秒'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.orange[100],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.orange, width: 2),
          ),
          child: const Text(
            '请点击所有的胡萝卜',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFFE65100),
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            padding: const EdgeInsets.all(16),
            itemCount: _gameVegetables.length,
            itemBuilder: (context, index) {
              return _buildVegetableItem(index);
            },
          ),
        ),
        if (!_isPlaying)
          Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton(
              onPressed: _startGame,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CAF50),
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                '开始游戏',
                style: TextStyle(fontSize: 24, color: Colors.white),
              ),
            ),
          ),
        const SizedBox(height: 24),
      ],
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
              color: Color(0xFF4CAF50),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVegetableItem(int index) {
    if (index < 0 || index >= _gameVegetables.length) {
      return const SizedBox.shrink();
    }
    final veg = _gameVegetables[index];
    final isFound = veg['isFound'] ?? false;
    final isTarget = veg['isTarget'] ?? false;

    return GestureDetector(
      onTap: () => _onVegetableTap(index),
      child: AnimatedOpacity(
        opacity: isFound ? 0 : 1,
        duration: const Duration(milliseconds: 300),
        child: Container(
          decoration: BoxDecoration(
            color: isTarget ? Colors.orange[100] : Colors.green[100],
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isTarget ? Colors.orange : Colors.green,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.2),
                spreadRadius: 2,
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  veg['emoji'] ?? '🥗',
                  style: const TextStyle(fontSize: 48),
                ),
                const SizedBox(height: 8),
                Text(
                  veg['name'] ?? '未知',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF333333),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
