import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';

class SoundMemoryPage extends StatefulWidget {
  const SoundMemoryPage({super.key});

  @override
  State<SoundMemoryPage> createState() => _SoundMemoryPageState();
}

class _SoundMemoryPageState extends State<SoundMemoryPage> {
  final List<String> _soundNames = [
    '猫叫',
    '狗吠',
    '门铃',
    '水滴',
    '鸟叫',
    '风声',
    '青蛙',
    '雷声'
  ];
  final List<Color> _buttonColors = [
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.yellow,
    Colors.purple,
    Colors.orange,
    Colors.cyan,
    Colors.pink,
  ];
  final List<String> _audioFiles = [
    'cat.mp3',
    'dog.mp3',
    'bell.mp3',
    'water.mp3',
    'bird.mp3',
    'wind.mp3',
    'frog.mp3',
    'thunder.mp3',
  ];

  List<int> _sequence = [];
  List<int> _userSequence = [];
  List<int> _buttonOrder = [];
  int _score = 0;
  int _level = 1;
  int _sequenceLength = 2;
  bool _isPlaying = false;
  bool _isUserTurn = false;
  int _soundCount = 4;
  late AudioPlayer _audioPlayer;
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _initAudio();
    _initGame();
  }

  Future<void> _initAudio() async {
    _audioPlayer = AudioPlayer();
    await _audioPlayer.setReleaseMode(ReleaseMode.stop);
  }

  void _initGame() {
    _sequence = [];
    _userSequence = [];
    _score = 0;
    _level = 1;
    _sequenceLength = 2;
    _isPlaying = false;
    _isUserTurn = false;
    _shuffleButtons();
    setState(() {});
  }

  void _shuffleButtons() {
    _buttonOrder = List.generate(_soundCount, (index) => index);
    _buttonOrder.shuffle(_random);
  }

  void _startRound() {
    setState(() {
      _sequence = [];
      _userSequence = [];
      _isPlaying = true;
      _isUserTurn = false;
    });

    for (int i = 0; i < _sequenceLength; i++) {
      _sequence.add(_random.nextInt(_soundCount));
    }

    _playSequence();
  }

  Future<void> _playSequence() async {
    for (int i = 0; i < _sequence.length; i++) {
      await Future.delayed(const Duration(milliseconds: 500));
      _highlightButton(_sequence[i]);
      await Future.delayed(const Duration(milliseconds: 800));
    }

    setState(() {
      _isPlaying = false;
      _isUserTurn = true;
    });
  }

  void _highlightButton(int index) {
    HapticFeedback.lightImpact();
    _playSound(index);
    setState(() {});
    Future.delayed(const Duration(milliseconds: 300), () {
      setState(() {});
    });
  }

  Future<void> _playSound(int index) async {
    if (index < _audioFiles.length) {
      await _audioPlayer.play(AssetSource('audio/${_audioFiles[index]}'));
    }
  }

  void _onButtonPressed(int index) {
    if (!_isUserTurn || _isPlaying) return;

    HapticFeedback.lightImpact();
    _playSound(_buttonOrder[index]);

    setState(() {
      _userSequence.add(_buttonOrder[index]);
    });

    final currentIndex = _userSequence.length - 1;
    if (_userSequence[currentIndex] != _sequence[currentIndex]) {
      HapticFeedback.heavyImpact();
      _showErrorDialog();
      return;
    }

    if (_userSequence.length == _sequence.length) {
      setState(() {
        _score += _level * 10;
        _level++;
        _sequenceLength++;
        _isUserTurn = false;
        _shuffleButtons();
      });
      HapticFeedback.heavyImpact();
      _showSuccessDialog();
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text(
          '正确！',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle,
              size: 64,
              color: Colors.green,
            ),
            const SizedBox(height: 16),
            Text(
              '得分: $_score',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              '下一关长度: $_sequenceLength',
              style: const TextStyle(fontSize: 20),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _startRound();
            },
            child: const Text(
              '继续',
              style: TextStyle(fontSize: 20),
            ),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text(
          '再试一次',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error,
              size: 64,
              color: Colors.red,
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
              _startRound();
            },
            child: const Text(
              '重试',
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
        title: const Text('声音记忆盒'),
        centerTitle: true,
        backgroundColor: const Color(0xFF9C27B0),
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
            Text(
              _isPlaying ? '请听声音...' : (_isUserTurn ? '请按顺序点击' : '点击开始'),
              style: const TextStyle(fontSize: 22, color: Color(0xFF666666)),
            ),
            const SizedBox(height: 24),
            if (!_isPlaying && !_isUserTurn)
              ElevatedButton(
                onPressed: _startRound,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF9C27B0),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  '开始',
                  style: TextStyle(fontSize: 24, color: Colors.white),
                ),
              ),
            const SizedBox(height: 32),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: GridView.builder(
                  gridDelegate: _soundCount <= 4
                      ? const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                        )
                      : const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                  itemCount: _soundCount,
                  itemBuilder: (context, index) {
                    return _buildSoundButton(_buttonOrder[index]);
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildDifficultyButton('初阶', 2, _soundCount == 2),
                  _buildDifficultyButton('进阶', 4, _soundCount == 4),
                  _buildDifficultyButton('高阶', 6, _soundCount == 6),
                  _buildDifficultyButton('专家', 8, _soundCount == 8),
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
              color: Color(0xFF9C27B0),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSoundButton(int index) {
    return GestureDetector(
      onTap: () => _onButtonPressed(index),
      child: Container(
        decoration: BoxDecoration(
          color: _buttonColors[index],
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: _buttonColors[index].withOpacity(0.3),
              spreadRadius: 2,
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.volume_up,
                size: 48,
                color: Colors.white,
              ),
              const SizedBox(height: 8),
              Text(
                _soundNames[index],
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDifficultyButton(String label, int count, bool isSelected) {
    return ElevatedButton(
      onPressed: () {
        setState(() {
          _soundCount = count;
          _initGame();
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor:
            isSelected ? const Color(0xFF7B1FA2) : const Color(0xFF9C27B0),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
            fontSize: 14,
            color: Colors.white,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
      ),
    );
  }
}
