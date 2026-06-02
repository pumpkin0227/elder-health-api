import 'package:flutter/material.dart';
import 'dart:math';
import 'package:elder_app/services/game_service.dart';

class MemoryMatchPage extends StatefulWidget {
  const MemoryMatchPage({super.key});

  @override
  _MemoryMatchPageState createState() => _MemoryMatchPageState();
}

class _MemoryMatchPageState extends State<MemoryMatchPage> {
  late GameService _gameService;
  List<int> cards = [];
  List<bool> flipped = [];
  List<bool> matched = [];
  int firstCard = -1;
  int secondCard = -1;
  bool isProcessing = false;
  bool isUploading = false;
  int wrongAttempts = 0;
  int pairsMatched = 0;
  int totalPairs = 6;
  DateTime startTime = DateTime.now();
  Map<String, dynamic> gameResult = {};

  @override
  void initState() {
    super.initState();
    _gameService = GameService();
    _initializeGame();
  }

  void _initializeGame() {
    // 3x4网格，6对卡片
    cards = List.generate(totalPairs, (index) => index + 1)..addAll(List.generate(totalPairs, (index) => index + 1));
    cards.shuffle(Random());
    flipped = List.filled(cards.length, false);
    matched = List.filled(cards.length, false);
    firstCard = -1;
    secondCard = -1;
    isProcessing = false;
    isUploading = false;
    wrongAttempts = 0;
    pairsMatched = 0;
    startTime = DateTime.now();
    gameResult = {};
  }

  void _flipCard(int index) {
    if (isProcessing || flipped[index] || matched[index]) {
      return;
    }

    setState(() {
      flipped[index] = true;

      if (firstCard == -1) {
        firstCard = index;
      } else {
        secondCard = index;
        isProcessing = true;

        if (cards[firstCard] == cards[secondCard]) {
          // 配对成功
          matched[firstCard] = true;
          matched[secondCard] = true;
          pairsMatched++;
          firstCard = -1;
          secondCard = -1;
          isProcessing = false;

          if (pairsMatched == totalPairs) {
            // 游戏结束
            _showGameOverDialog();
          }
        } else {
          // 配对失败
          wrongAttempts++;
          Future.delayed(const Duration(seconds: 1), () {
            setState(() {
              flipped[firstCard] = false;
              flipped[secondCard] = false;
              firstCard = -1;
              secondCard = -1;
              isProcessing = false;
            });
          });
        }
      }
    });
  }

  void _showGameOverDialog() async {
    final duration = DateTime.now().difference(startTime);
    final totalTime = duration.inMilliseconds;

    setState(() {
      isUploading = true;
    });

    // 上传游戏数据
    final result = await _gameService.uploadMemoryGameData(
      elderId: 'elder001',
      totalTimeMs: totalTime,
      wrongAttempts: wrongAttempts,
      pairsMatched: pairsMatched,
    );

    setState(() {
      isUploading = false;
      gameResult = result;
    });

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('游戏完成！'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('总耗时: ${(totalTime / 1000).toStringAsFixed(1)}秒'),
              Text('错误次数: $wrongAttempts'),
              Text('正确率: ${((totalPairs / (totalPairs + wrongAttempts)) * 100).toStringAsFixed(1)}%'),
              if (gameResult.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('认知得分: ${gameResult['score']}'),
                Text('等级: ${gameResult['level']}'),
                if (gameResult['suggestions'] != null && gameResult['suggestions'].isNotEmpty)
                  Column(
                    children: [
                      const SizedBox(height: 8),
                      const Text('建议:'),
                      ...(gameResult['suggestions'] as List).map<Widget>((suggestion) {
                        return Text('- $suggestion');
                      }),
                    ],
                  ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _initializeGame();
              },
              child: const Text('再玩一次'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: const Text('返回'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('记忆配对'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 16),
            Text(
              '找到所有配对的卡片',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              shrinkWrap: true,
              itemCount: cards.length,
              itemBuilder: (context, index) {
                return GestureDetector(
                  onTap: () => _flipCard(index),
                  child: Container(
                    decoration: BoxDecoration(
                      color: flipped[index] || matched[index] ? Colors.white : Colors.blue,
                      borderRadius: BorderRadius.circular(8),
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
                      child: flipped[index] || matched[index]
                          ? Text(
                              '${cards[index]}',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : const Icon(
                              Icons.question_mark,
                              size: 32,
                              color: Colors.white,
                            ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 32),
            Text(
              '错误次数: $wrongAttempts',
              style: const TextStyle(
                fontSize: 16,
              ),
            ),
            Text(
              '已配对: $pairsMatched/$totalPairs',
              style: const TextStyle(
                fontSize: 16,
              ),
            ),
            if (isUploading)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: CircularProgressIndicator(),
              ),
          ],
        ),
      ),
    );
  }
}