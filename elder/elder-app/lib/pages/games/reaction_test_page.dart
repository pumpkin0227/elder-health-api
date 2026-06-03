import 'package:flutter/material.dart';
import 'dart:math';
import 'package:elder_app/services/game_service.dart';

class ReactionTestPage extends StatefulWidget {
  const ReactionTestPage({super.key});

  @override
  _ReactionTestPageState createState() => _ReactionTestPageState();
}

class _ReactionTestPageState extends State<ReactionTestPage> {
  late GameService _gameService;
  String status = '准备开始';
  Color buttonColor = Colors.grey;
  bool isWaiting = false;
  bool isGreen = false;
  bool isUploading = false;
  DateTime? greenTime;
  List<int> reactionTimes = [];
  int prematureCount = 0;
  int validAttempts = 0;
  int totalAttempts = 5;
  Map<String, dynamic> testResult = {};

  @override
  void initState() {
    super.initState();
    _gameService = GameService();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('反应测试'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        status,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 48),
                      GestureDetector(
                        onTap: () => _handleTap(),
                        child: Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            color: buttonColor,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.3),
                                spreadRadius: 4,
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              isGreen ? '点击!' : '等待',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        '有效尝试: $validAttempts/$totalAttempts',
                        style: const TextStyle(
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '抢跑次数: $prematureCount',
                        style: const TextStyle(
                          fontSize: 16,
                        ),
                      ),
                      if (reactionTimes.isNotEmpty)
                        Text(
                          '平均反应时间: ${reactionTimes.reduce((a, b) => a + b) ~/ reactionTimes.length}ms',
                          style: const TextStyle(
                            fontSize: 16,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => _startTest(),
                child: const Text('开始测试'),
              ),
              if (isUploading)
                const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: CircularProgressIndicator(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _startTest() {
    setState(() {
      status = '准备开始';
      buttonColor = Colors.grey;
      isWaiting = false;
      isGreen = false;
      isUploading = false;
      reactionTimes = [];
      prematureCount = 0;
      validAttempts = 0;
      testResult = {};
    });

    Future.delayed(const Duration(seconds: 1), () {
      _startNextRound();
    });
  }

  void _startNextRound() {
    if (validAttempts >= totalAttempts) {
      _showTestComplete();
      return;
    }

    setState(() {
      status = '等待绿色';
      buttonColor = Colors.grey;
      isWaiting = true;
      isGreen = false;
    });

    // 随机延迟1-3秒
    final delay = 1000 + Random().nextInt(2000);
    Future.delayed(Duration(milliseconds: delay), () {
      if (mounted) {
        setState(() {
          status = '点击!';
          buttonColor = Colors.green;
          isGreen = true;
          greenTime = DateTime.now();
        });
      }
    });
  }

  void _handleTap() {
    if (!isWaiting) return;

    if (!isGreen) {
      // 抢跑
      setState(() {
        prematureCount++;
        status = '抢跑了! 重新开始';
      });
      Future.delayed(const Duration(seconds: 1), () {
        _startNextRound();
      });
    } else {
      // 有效点击
      final reactionTime = DateTime.now().difference(greenTime!).inMilliseconds;
      reactionTimes.add(reactionTime);
      validAttempts++;

      setState(() {
        status = '反应时间: ${reactionTime}ms';
        buttonColor = Colors.grey;
        isGreen = false;
        isWaiting = false;
      });

      Future.delayed(const Duration(seconds: 1), () {
        _startNextRound();
      });
    }
  }

  void _showTestComplete() async {
    if (reactionTimes.isEmpty) return;

    final avgReactionTime = reactionTimes.reduce((a, b) => a + b) ~/ reactionTimes.length;
    String level = '';
    if (avgReactionTime < 400) {
      level = '优秀';
    } else if (avgReactionTime < 600) {
      level = '正常';
    } else {
      level = '偏慢';
    }

    setState(() {
      isUploading = true;
    });

    // 上传测试数据
    final result = await _gameService.uploadReactionGameData(
      elderId: 'elder001',
      reactionTimesMs: reactionTimes,
      avgReactionTimeMs: avgReactionTime,
      prematureCount: prematureCount,
      validAttempts: validAttempts,
    );

    setState(() {
      isUploading = false;
      testResult = result;
    });

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('测试完成！'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('平均反应时间: ${avgReactionTime}ms'),
              Text('等级: $level'),
              Text('抢跑次数: $prematureCount'),
              if (testResult.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('认知得分: ${testResult['score']}'),
                Text('评价: ${testResult['level']}'),
                if (testResult['suggestions'] != null && testResult['suggestions'].isNotEmpty)
                  Column(
                    children: [
                      const SizedBox(height: 8),
                      const Text('建议:'),
                      ...(testResult['suggestions'] as List).map<Widget>((suggestion) {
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
                _startTest();
              },
              child: const Text('再测一次'),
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
}