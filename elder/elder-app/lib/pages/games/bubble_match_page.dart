import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class BubbleMatchPage extends StatefulWidget {
  const BubbleMatchPage({super.key});

  @override
  State<BubbleMatchPage> createState() => _BubbleMatchPageState();
}

class _BubbleMatchPageState extends State<BubbleMatchPage> {
  List<int> _cards = [];
  List<bool> _flipped = [];
  List<bool> _matched = [];
  int _firstCardIndex = -1;
  int _score = 0;
  int _moves = 0;
  bool _isProcessing = false;
  int _gridSize = 4;
  int _colorCount = 4;

  final List<Color> _colors = [
    Colors.red,
    Colors.blue,
    Colors.yellow,
    Colors.green,
    Colors.orange,
    Colors.purple,
  ];

  @override
  void initState() {
    super.initState();
    _initGame();
  }

  void _initGame() {
    final totalCards = _gridSize * _gridSize;
    final pairs = totalCards ~/ 2;
    
    _cards = [];
    for (int i = 0; i < pairs; i++) {
      _cards.add(i % _colorCount);
      _cards.add(i % _colorCount);
    }
    _cards.shuffle();
    
    _flipped = List.filled(totalCards, false);
    _matched = List.filled(totalCards, false);
    _firstCardIndex = -1;
    _score = 0;
    _moves = 0;
    _isProcessing = false;
    setState(() {});
  }

  void _onCardTap(int index) {
    if (_isProcessing || _flipped[index] || _matched[index]) return;

    HapticFeedback.lightImpact();
    setState(() {
      _flipped[index] = true;
    });

    if (_firstCardIndex == -1) {
      _firstCardIndex = index;
    } else {
      _isProcessing = true;
      _moves++;

      if (_cards[_firstCardIndex] == _cards[index]) {
        HapticFeedback.heavyImpact();
        setState(() {
          _matched[_firstCardIndex] = true;
          _matched[index] = true;
          _score += 10;
          _firstCardIndex = -1;
          _isProcessing = false;
        });

        if (_matched.every((m) => m)) {
          _showCompletionDialog();
        }
      } else {
        Future.delayed(const Duration(milliseconds: 1000), () {
          setState(() {
            _flipped[_firstCardIndex] = false;
            _flipped[index] = false;
            _firstCardIndex = -1;
            _isProcessing = false;
          });
        });
      }
    }
  }

  void _showCompletionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text(
          '完成！',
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
              '步数: $_moves',
              style: const TextStyle(fontSize: 20),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _initGame();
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
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('彩色泡泡配对'),
        centerTitle: true,
        backgroundColor: const Color(0xFF50E3C2),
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
                  _buildScoreCard('步数', _moves.toString()),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: _gridSize,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: _cards.length,
                  itemBuilder: (context, index) {
                    return _buildCard(index);
                  },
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
                      _gridSize = 2;
                      _colorCount = 2;
                      _initGame();
                    });
                  }),
                  _buildDifficultyButton('进阶', () {
                    setState(() {
                      _gridSize = 4;
                      _colorCount = 4;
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
              color: Color(0xFF1E88E5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(int index) {
    return GestureDetector(
      onTap: () => _onCardTap(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: _matched[index]
              ? Colors.transparent
              : (_flipped[index] ? _colors[_cards[index]] : Colors.grey[400]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: (_flipped[index] || _matched[index])
                  ? _colors[_cards[index]].withOpacity(0.3)
                  : Colors.grey.withOpacity(0.2),
              spreadRadius: 2,
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: _matched[index]
            ? const Icon(
                Icons.check_circle,
                size: 40,
                color: Colors.green,
              )
            : null,
      ),
    );
  }

  Widget _buildDifficultyButton(String label, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF1E88E5),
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