import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/socratic_models.dart';
import '../../services/socratic_service.dart';
import '../../services/voice_service.dart';
import '../../widgets/voice_chat_bubble.dart';

class QuickScreeningPage extends StatefulWidget {
  final String userId;
  final bool isScheduled;

  const QuickScreeningPage({
    Key? key,
    required this.userId,
    this.isScheduled = false,
  }) : super(key: key);

  @override
  State<QuickScreeningPage> createState() => _QuickScreeningPageState();
}

class _QuickScreeningPageState extends State<QuickScreeningPage> {
  final SocraticService _socraticService = SocraticService();
  final VoiceService _voiceService = VoiceService();
  
  String? _sessionId;
  List<String> _questions = [];
  int _currentQuestionIndex = 0;
  String? _currentAnswer;
  bool _isLoading = true;
  bool _isListening = false;
  bool _isSpeaking = false;
  String? _partialText;
  
  List<Map<String, String>> _chatHistory = [];
  List<String> _riskFlags = [];
  String? _summary;
  String? _recommendedAction;
  DateTime? _questionStartTime;
  
  @override
  void initState() {
    super.initState();
    _initializeAndStart();
  }

  Future<void> _initializeAndStart() async {
    await _voiceService.initialize();
    
    _voiceService.stateStream.listen((state) {
      if (mounted) {
        setState(() {
          _isListening = state == VoiceServiceState.listening;
          _isSpeaking = state == VoiceServiceState.speaking;
        });
      }
    });

    _voiceService.recognizedWordsStream.listen((words) {
      if (mounted) {
        setState(() {
          _partialText = words;
        });
      }
    });

    await _startSession();
  }

  Future<void> _startSession() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final startResponse = await _socraticService.startSession(
        userId: widget.userId,
        mode: 'screening',
      );

      _sessionId = startResponse.sessionId;
      
      final questionsResponse = await _socraticService.getScreeningQuestions(
        widget.userId,
        count: 5,
      );

      _questions = questionsResponse.questions;

      if (_questions.isNotEmpty) {
        _chatHistory.add({
          'role': 'assistant',
          'message': _questions[0],
        });
        _currentQuestionIndex = 0;
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _questionStartTime = DateTime.now();
        if (_questions.isNotEmpty) {
          await _speakQuestion(_questions[0]);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showError('启动筛查失败: $e');
      }
    }
  }

  Future<void> _speakQuestion(String question) async {
    await _voiceService.speak(question);
  }

  Future<void> _startListening() async {
    if (_isListening) {
      await _voiceService.stopListening();
      return;
    }

    await _voiceService.startListening(
      onResult: (String words) {
        if (words.isNotEmpty) {
          _submitAnswer(words);
        }
      },
      onPartialResult: (String words) {
        setState(() {
          _partialText = words;
        });
      },
    );
  }

  Future<void> _submitAnswer(String answer) async {
    if (_sessionId == null) return;

    setState(() {
      _currentAnswer = answer;
      _chatHistory.add({
        'role': 'user',
        'message': answer,
      });
      _isListening = false;
      _partialText = null;
    });

    final thinkingTime = _questionStartTime != null
        ? DateTime.now().difference(_questionStartTime!).inMilliseconds / 1000.0
        : null;

    try {
      final response = await _socraticService.submitAnswer(
        sessionId: _sessionId!,
        answer: answer,
        thinkingTime: thinkingTime,
      );

      if (response.isCompleted) {
        await _showSummary(response);
      } else if (response.nextQuestion != null) {
        _currentQuestionIndex++;
        
        if (_currentQuestionIndex < _questions.length) {
          setState(() {
            _currentAnswer = null;
            _chatHistory.add({
              'role': 'assistant',
              'message': _questions[_currentQuestionIndex],
            });
          });
          _questionStartTime = DateTime.now();
          await _speakQuestion(_questions[_currentQuestionIndex]);
        }
      }
    } catch (e) {
      _showError('提交回答失败: $e');
    }
  }

  Future<void> _showSummary(AnswerResponse response) async {
    setState(() {
      _summary = response.summary;
      _recommendedAction = response.recommendedAction;
      _riskFlags = response.riskFlags ?? [];
    });

    final summaryText = '''
健康筛查完成！

${response.summary ?? ''}

建议：${response.recommendedAction ?? ''}
''';

    await _voiceService.speak(summaryText);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  Future<void> _cancelSession() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认取消'),
        content: const Text('确定要取消这次筛查吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('继续筛查'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('取消'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _voiceService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('每日健康筛查'),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: _cancelSession,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (widget.isScheduled)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    color: Colors.blue.withOpacity(0.1),
                    child: const Row(
                      children: [
                        Icon(Icons.schedule, color: Colors.blue),
                        SizedBox(width: 8),
                        Text(
                          '定时健康筛查',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.blue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_riskFlags.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    color: Colors.orange.withOpacity(0.1),
                    child: Wrap(
                      spacing: 8,
                      children: _riskFlags.map((flag) {
                        return Chip(
                          label: Text(
                            _getRiskLabel(flag),
                            style: const TextStyle(fontSize: 12),
                          ),
                          backgroundColor: Colors.orange.withOpacity(0.2),
                        );
                      }).toList(),
                    ),
                  ),
                _buildProgressIndicator(),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _chatHistory.length,
                    itemBuilder: (context, index) {
                      final chat = _chatHistory[index];
                      final isUser = chat['role'] == 'user';
                      return VoiceChatBubble(
                        message: chat['message']!,
                        isUser: isUser,
                        isListening: !isUser && _isListening && index == _chatHistory.length - 1,
                        isSpeaking: !isUser && _isSpeaking && index == _chatHistory.length - 1,
                        partialText: !isUser && _isListening ? _partialText : null,
                      );
                    },
                  ),
                ),
                if (_summary != null)
                  _buildSummaryCard(),
                _buildInputArea(),
              ],
            ),
    );
  }

  Widget _buildProgressIndicator() {
    final totalQuestions = _questions.length > 0 ? _questions.length : 5;
    final currentQuestion = _currentQuestionIndex + 1;
    final progress = totalQuestions > 0 ? currentQuestion / totalQuestions : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '问题 $currentQuestion / $totalQuestions',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${(progress * 100).toInt()}%',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(
              Theme.of(context).primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),
              SizedBox(width: 8),
              Text(
                '筛查完成',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _summary ?? '',
            style: const TextStyle(fontSize: 14),
          ),
          if (_recommendedAction != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lightbulb, color: Colors.orange),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _recommendedAction!,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_summary == null)
              Text(
                '请回答上面的问题',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: VoiceInputButton(
                    isListening: _isListening,
                    isEnabled: _summary == null && !_isSpeaking,
                    onTap: _startListening,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _summary != null
                        ? () => Navigator.pop(context)
                        : null,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: Text(
                      _summary != null ? '完成' : '跳过',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _isListening
                  ? '请说话...'
                  : (_isSpeaking
                      ? 'AI正在说话...'
                      : '点击麦克风回答问题'),
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getRiskLabel(String risk) {
    switch (risk) {
      case 'fall_risk':
        return '跌倒风险';
      case 'cognitive_risk':
        return '认知风险';
      case 'medication_risk':
        return '用药风险';
      case 'emergency':
        return '紧急情况';
      default:
        return risk;
    }
  }
}
