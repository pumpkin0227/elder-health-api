import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:elder_app/services/deepseek_service.dart';
import 'package:elder_app/services/database_service.dart';
import 'package:elder_app/services/emergency_warning_service.dart';
import 'package:elder_app/models/chat_message.dart';
import 'package:elder_app/models/feedback_record.dart';
import 'package:elder_app/models/user_profile.dart';
import 'package:elder_app/pages/health_assistant/profile_edit_page.dart';
import 'package:elder_app/pages/health_assistant/settings_page.dart';

class HealthAssistantPage extends StatefulWidget {
  const HealthAssistantPage({super.key});

  @override
  State<HealthAssistantPage> createState() => _HealthAssistantPageState();
}

class _HealthAssistantPageState extends State<HealthAssistantPage> {
  final DeepSeekService _deepSeekService = DeepSeekService();
  final EmergencyWarningService _emergencyService = EmergencyWarningService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final SpeechToText _speechToText = SpeechToText();

  List<ChatMessage> _messages = [];
  bool _isLoading = false;
  bool _isListening = false;
  bool _isOffline = false;
  final Set<int> _feedbackGiven = {};

  final List<String> _quickQuestions = [
    '我该怎么喝水？每天能喝多少？',
    '我感觉很累、没力气，是贫血吗？',
    '透出液浑浊了，是感染吗？',
    '老年人如何预防骨质疏松？',
    '血压高应该注意什么？',
    '糖尿病患者饮食要注意什么？',
    '睡眠不好怎么办？',
    '如何保护眼睛？',
  ];

  @override
  void initState() {
    super.initState();
    _checkPrivacyPolicy();
    _loadMessages();
    _initSpeech();
  }

  Future<void> _checkPrivacyPolicy() async {
    final prefs = await SharedPreferences.getInstance();
    final accepted = prefs.getBool('privacy_accepted') ?? false;
    if (!accepted && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showPrivacyDialog();
      });
    }
  }

  Future<void> _loadMessages() async {
    try {
      final savedMessages =
          await DatabaseService.instance.getRecentMessages(limit: 50);
      if (mounted) {
        setState(() => _messages = savedMessages);
      }
    } catch (e) {
      debugPrint('加载历史消息失败：$e');
    }
  }

  Future<void> _initSpeech() async {
    await _speechToText.initialize(
      onStatus: (status) {
        if (mounted) {
          setState(() {
            _isListening = status == 'listening';
          });
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() => _isListening = false);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('健康助手'),
        centerTitle: true,
        backgroundColor: const Color(0xFFF5A623),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: '健康档案',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => const ProfileEditPage()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: '设置',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsPage()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (_isOffline)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.orange[100],
              child: Row(
                children: [
                  Icon(Icons.wifi_off, color: Colors.orange[700], size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '当前处于离线模式，部分功能受限',
                      style: TextStyle(color: Colors.orange[800], fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _buildMessageList(),
          ),
          _buildQuickQuestions(),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildMessageList() {
    if (_messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.health_and_safety,
              size: 80,
              color: Colors.blue[100],
            ),
            const SizedBox(height: 24),
            Text(
              '欢迎使用健康助手',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '点击下方快速问题开始咨询',
              style: TextStyle(
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[index];
        return _buildMessageBubble(message, index);
      },
    );
  }

  Widget _buildMessageBubble(ChatMessage message, int index) {
    final isUser = message.isUser;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: CircleAvatar(
                backgroundColor: Color(0xFF4A90E2),
                child: Icon(Icons.health_and_safety, color: Colors.white),
              ),
            ),
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isUser ? const Color(0xFFF5A623) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.1),
                        spreadRadius: 2,
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    message.content,
                    style: TextStyle(
                      fontSize: 14,
                      color: isUser ? Colors.white : const Color(0xFF333333),
                      height: 1.5,
                    ),
                  ),
                ),
                if (!isUser && message.id != null)
                  _buildFeedbackButtons(message.id!),
              ],
            ),
          ),
          if (isUser)
            const Padding(
              padding: EdgeInsets.only(left: 8),
              child: CircleAvatar(
                backgroundColor: Colors.grey,
                child: Icon(Icons.person_outline, color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFeedbackButtons(int messageId) {
    if (_feedbackGiven.contains(messageId)) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          '感谢您的反馈！',
          style: TextStyle(fontSize: 10, color: Colors.grey[500]),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '这个回答有用吗？',
            style: TextStyle(fontSize: 10, color: Colors.grey[600]),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => _submitFeedback(messageId, true),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.thumb_up_outlined,
                size: 16,
                color: Colors.grey[600],
              ),
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: () => _submitFeedback(messageId, false),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.thumb_down_outlined,
                size: 16,
                color: Colors.grey[600],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitFeedback(int messageId, bool isHelpful) async {
    setState(() => _feedbackGiven.add(messageId));
    try {
      await DatabaseService.instance.saveFeedback(
        FeedbackRecord(
          messageId: messageId,
          isHelpful: isHelpful,
          timestamp: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    } catch (e) {
      debugPrint('保存反馈失败：$e');
    }
  }

  Widget _buildQuickQuestions() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey, width: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '快速提问',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _quickQuestions.map((question) {
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  child: ElevatedButton(
                    onPressed: () => _sendMessage(question),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE8F4FD),
                      foregroundColor: const Color(0xFF4A90E2),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      question,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey, width: 0.5)),
      ),
      child: SafeArea(
        child: Row(
          children: [
            IconButton(
              onPressed: _toggleListening,
              icon: Icon(
                _isListening ? Icons.mic : Icons.mic_none,
                color: _isListening ? Colors.red : const Color(0xFFF5A623),
              ),
            ),
            Expanded(
              child: TextField(
                controller: _messageController,
                decoration: InputDecoration(
                  hintText: '请输入您的健康问题...',
                  hintStyle: TextStyle(color: Colors.grey[400]),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF5F7FA),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onSubmitted: (value) => _sendMessage(value),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : () => _sendMessage(_messageController.text),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF5A623),
                padding: const EdgeInsets.all(12),
                shape: const CircleBorder(),
                elevation: 0,
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.send, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speechToText.stop();
    } else {
      final available = await _speechToText.initialize();
      if (available) {
        await _speechToText.listen(
          onResult: (result) {
            if (result.recognizedWords.isNotEmpty) {
              _messageController.text = result.recognizedWords;
            }
          },
          localeId: 'zh_CN',
          listenFor: const Duration(seconds: 30),
        );
      }
    }
  }

  Future<void> _sendMessage(String message) async {
    if (message.trim().isEmpty || _isLoading) return;

    final warningLevel = _emergencyService.checkMessage(message);
    if (warningLevel != WarningLevel.normal && mounted) {
      await _emergencyService.showWarningDialog(context, warningLevel);
      if (warningLevel == WarningLevel.critical) {
        return;
      }
    }

    final userMessage = ChatMessage(
      role: 'user',
      content: message,
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );

    setState(() {
      _messages.add(userMessage);
      _messageController.clear();
      _isLoading = true;
    });

    _scrollToBottom();

    try {
      final savedId =
          await DatabaseService.instance.saveChatMessage(userMessage);
      final updatedUserMessage = userMessage.copyWith(id: savedId);
      final index = _messages.indexOf(userMessage);
      if (index != -1) {
        setState(() => _messages[index] = updatedUserMessage);
      }

      final chatResponse = await _deepSeekService.sendMessage(message);

      final assistantMessage = ChatMessage(
        role: 'assistant',
        content: chatResponse.answer,
        timestamp: DateTime.now().millisecondsSinceEpoch,
        intent: chatResponse.intent,
        confidence: chatResponse.confidence,
        sources: chatResponse.sources,
        warningLevel: chatResponse.warningLevel,
      );

      final assistantId =
          await DatabaseService.instance.saveChatMessage(assistantMessage);
      final updatedAssistantMessage =
          assistantMessage.copyWith(id: assistantId);

      setState(() {
        _messages.add(updatedAssistantMessage);
      });

      if (chatResponse.warningLevel == 'high' && mounted) {
        await _emergencyService.showWarningDialog(
            context, WarningLevel.critical);
      } else if (chatResponse.warningLevel == 'medium' && mounted) {
        await _emergencyService.showWarningDialog(context, WarningLevel.warning);
      }
    } catch (e) {
      final errorMessage = ChatMessage(
        role: 'assistant',
        content: '抱歉，暂时无法回答您的问题，请稍后重试。\n错误信息：$e',
        timestamp: DateTime.now().millisecondsSinceEpoch,
      );

      final errorId =
          await DatabaseService.instance.saveChatMessage(errorMessage);
      setState(() {
        _messages.add(errorMessage.copyWith(id: errorId));
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients && mounted) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showPrivacyDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('隐私政策'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '欢迎使用健康助手！',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              Text(
                '在使用本应用前，请仔细阅读我们的隐私政策：\n\n'
                '1. 数据本地存储：您的所有健康数据、对话记录等信息都只会存储在您的本地设备上，不会上传到任何服务器。\n\n'
                '2. 数据安全：我们承诺保护您的个人隐私安全。\n\n'
                '3. 用户控制：您可以随时在设置中导出、清除或删除所有个人数据。',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('拒绝'),
          ),
          ElevatedButton(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('privacy_accepted', true);
              if (mounted) Navigator.pop(context);
            },
            child: const Text('同意'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _speechToText.stop();
    super.dispose();
  }
}
