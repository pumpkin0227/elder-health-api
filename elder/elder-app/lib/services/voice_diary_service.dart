import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:path_provider/path_provider.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';

class VoiceDiaryService {
  FlutterSoundRecorder? _recorder;
  FlutterSoundPlayer? _player;
  SpeechToText? _speechToText;
  bool _isRecording = false;
  bool _isPlaying = false;
  String? _recordingPath;
  String _currentTranscription = '';
  List<HesitationWordInfo> _hesitationWords = [];
  bool _speechEnabled = false;
  Function(String)? _onTranscriptionUpdate;
  bool _isInitialized = false;
  String? _lastError;

  static const String _diaryRecordsKey = 'voice_diary_records';
  static const String _weeklyReminderKey = 'weekly_reminder_enabled';
  static const String _lastRecordingDateKey = 'last_recording_date';

  bool get isInitialized => _isInitialized;
  String? get lastError => _lastError;

  Future<void> initialize() async {
    try {
      await _requestPermissions();

      _recorder = FlutterSoundRecorder();
      await _recorder?.openRecorder();
      await _recorder?.setSubscriptionDuration(const Duration(milliseconds: 100));

      _player = FlutterSoundPlayer();
      await _player?.openPlayer();

      _speechToText = SpeechToText();
      bool available = false;
      try {
        available = await _speechToText?.initialize(
          onStatus: (status) {
            print('语音识别状态: $status');
          },
          onError: (errorNotification) {
            print('语音识别错误: ${errorNotification.errorMsg}');
            _lastError = errorNotification.errorMsg;
          },
        ) ?? false;
      } catch (e) {
        print('语音识别初始化异常: $e');
        available = false;
      }
      _speechEnabled = available;
      _isInitialized = true;
      _lastError = null;
    } catch (e) {
      print('初始化失败: $e');
      _lastError = '初始化失败: $e';
      _isInitialized = false;
    }
  }

  Future<void> _requestPermissions() async {
    await Permission.microphone.request();
    await Permission.storage.request();
    await Permission.manageExternalStorage.request();
  }

  void setTranscriptionUpdateCallback(Function(String) callback) {
    _onTranscriptionUpdate = callback;
  }

  Future<bool> startRecording() async {
    if (_isRecording) return false;
    if (!_isInitialized) {
      _lastError = '服务未初始化';
      return false;
    }

    try {
      final directory = await getApplicationDocumentsDirectory();
      _recordingPath =
          '${directory.path}/diary_${DateTime.now().millisecondsSinceEpoch}.aac';

      await _recorder?.startRecorder(
        toFile: _recordingPath,
        codec: Codec.aacADTS,
      );

      if (_speechEnabled && _speechToText != null) {
        await _speechToText?.listen(
          onResult: (SpeechRecognitionResult result) {
            _currentTranscription = result.recognizedWords;
            _onTranscriptionUpdate?.call(_currentTranscription);
          },
          listenFor: const Duration(minutes: 5),
          pauseFor: const Duration(seconds: 3),
          localeId: 'zh_CN',
          partialResults: true,
        );
      }

      _isRecording = true;
      _lastError = null;
      return true;
    } catch (e) {
      print('录音启动失败: $e');
      _lastError = '录音启动失败: $e';
      return false;
    }
  }

  Future<VoiceDiaryRecord?> stopRecording() async {
    if (!_isRecording) return null;

    try {
      await _recorder?.stopRecorder();

      await Future.delayed(const Duration(milliseconds: 500));

      _speechToText?.stop();
      _isRecording = false;

      if (_recordingPath != null) {
        final file = File(_recordingPath!);
        if (await file.exists()) {
          final fileSize = await file.length();
          if (fileSize < 100) {
            _lastError = '录音文件太小，请重新录制';
            return null;
          }

          final analysisResult = await analyzeRecording(_recordingPath!);
          return VoiceDiaryRecord(
            id: DateTime.now().millisecondsSinceEpoch,
            audioPath: _recordingPath!,
            transcription: _currentTranscription.isNotEmpty
                ? _currentTranscription
                : analysisResult['text'] ?? '',
            logicScore: analysisResult['logicScore'] ?? 0,
            emotion: analysisResult['emotion'] ?? '中性',
            hesitationWords: _hesitationWords,
            recordingDate: DateTime.now(),
            averageSentenceLength: analysisResult['averageSentenceLength'] ?? 0,
            fillerWordRatio: analysisResult['fillerWordRatio'] ?? 0,
          );
        } else {
          _lastError = '录音文件不存在';
          print('录音文件不存在: $_recordingPath');
        }
      }
    } catch (e) {
      print('停止录音失败: $e');
      _lastError = '停止录音失败: $e';
    }
    return null;
  }

  Future<void> playRecording(String audioPath) async {
    if (_isPlaying) return;

    try {
      await _player?.startPlayer(
        fromURI: audioPath,
        codec: Codec.aacADTS,
      );
      _isPlaying = true;
    } catch (e) {
      print('播放失败: $e');
      _lastError = '播放失败: $e';
    }
  }

  Future<void> stopPlaying() async {
    if (!_isPlaying) return;
    await _player?.stopPlayer();
    _isPlaying = false;
  }

  Future<Map<String, dynamic>> analyzeRecording(String audioPath) async {
    await Future.delayed(const Duration(seconds: 1));

    String text =
        _currentTranscription.isNotEmpty ? _currentTranscription : '（无语音转文字内容）';

    final hesitationWords = _detectHesitationWords(text);
    _hesitationWords = hesitationWords;

    final logicScore = _calculateLogicScore(text, hesitationWords);
    final emotion = _analyzeEmotion(text);
    final sentenceLength = _calculateAverageSentenceLength(text);
    final fillerRatio = _calculateFillerWordRatio(text, hesitationWords);

    return {
      'text': text,
      'logicScore': logicScore,
      'emotion': emotion,
      'hesitationWords': hesitationWords.map((w) => w.word).toList(),
      'averageSentenceLength': sentenceLength,
      'fillerWordRatio': fillerRatio,
    };
  }

  List<HesitationWordInfo> _detectHesitationWords(String text) {
    final hesitationPatterns = [
      '嗯',
      '啊',
      '呢',
      '吧',
      '嘛',
      '哈',
      '呃',
      '哦',
      '呀',
      '噢',
      '那个',
      '这个',
      '然后',
      '所以',
      '就是',
      '其实',
      '可能',
      '大概',
      '好像',
      '应该',
      '差不多',
      '基本上',
      '一般来说',
      '总的来说',
      '怎么说呢',
      '怎么说',
      '你知道',
      '我说',
      '就是说',
      '好吧',
      '对吧',
      '是吧',
      '好吗',
      '行吗',
      '可以吧',
      '大概吧',
    ];

    final detectedHesitations = <HesitationWordInfo>[];
    final lowerText = text.toLowerCase();

    for (final pattern in hesitationPatterns) {
      int count = 0;
      int index = 0;
      final lowerPattern = pattern.toLowerCase();

      while ((index = lowerText.indexOf(lowerPattern, index)) != -1) {
        count++;
        detectedHesitations.add(HesitationWordInfo(
          word: pattern,
          position: index,
          context: _getWordContext(text, index, pattern.length),
        ));
        index += pattern.length;
      }
    }

    return detectedHesitations;
  }

  String _getWordContext(String text, int position, int wordLength) {
    final start = (position - 10).clamp(0, text.length);
    final end = (position + wordLength + 10).clamp(0, text.length);
    return '...${text.substring(start, end)}...';
  }

  double _calculateLogicScore(
      String text, List<HesitationWordInfo> hesitations) {
    if (text.isEmpty) return 0;

    final baseScore = 100.0;

    final fillerDeduction = hesitations.length * 3;

    final sentences = text.split(RegExp(r'[。！？；\n]'));
    int transitionWords = 0;
    final transitionPatterns = [
      '然后',
      '所以',
      '因为',
      '但是',
      '于是',
      '接着',
      '最后',
      '首先',
      '其次'
    ];

    for (final sentence in sentences) {
      for (final pattern in transitionPatterns) {
        if (sentence.contains(pattern)) {
          transitionWords++;
        }
      }
    }

    final transitionBonus = (transitionWords * 2).clamp(0, 15);

    final sentenceLengthVariance = _calculateSentenceLengthVariance(text);
    final variancePenalty = (sentenceLengthVariance * 0.5).clamp(0, 10);

    return (baseScore - fillerDeduction + transitionBonus - variancePenalty)
        .clamp(0, 100);
  }

  double _calculateSentenceLengthVariance(String text) {
    final sentences =
        text.split(RegExp(r'[。！？；\n]')).where((s) => s.trim().isNotEmpty);
    if (sentences.length < 2) return 0;

    final lengths = sentences.map((s) => s.trim().length).toList();
    final mean = lengths.reduce((a, b) => a + b) / lengths.length;
    final variance =
        lengths.map((l) => (l - mean) * (l - mean)).reduce((a, b) => a + b) /
            lengths.length;
    return variance;
  }

  String _analyzeEmotion(String text) {
    if (text.isEmpty) return '中性';

    final positiveWords = [
      '开心',
      '高兴',
      '快乐',
      '幸福',
      '愉快',
      '美好',
      '棒',
      '不错',
      '好',
      '喜欢',
      '爱',
      '谢谢',
      '感谢',
      '温暖',
      '舒服',
      '满意',
      '期待',
      '兴奋',
      '激动',
      '欢乐',
      '欢快',
      '喜悦',
      '乐观',
      '积极'
    ];

    final negativeWords = [
      '难过',
      '伤心',
      '痛苦',
      '害怕',
      '担心',
      '紧张',
      '焦虑',
      '烦恼',
      '郁闷',
      '沮丧',
      '失望',
      '遗憾',
      '后悔',
      '无奈',
      '累',
      '疲惫',
      '困难',
      '麻烦',
      '糟糕',
      '可恶',
      '讨厌',
      '怨恨',
      '愤怒',
      '生气'
    ];

    int positiveCount = 0;
    int negativeCount = 0;

    for (final word in positiveWords) {
      if (text.contains(word)) positiveCount++;
    }

    for (final word in negativeWords) {
      if (text.contains(word)) negativeCount++;
    }

    if (positiveCount > negativeCount) {
      return '积极';
    } else if (negativeCount > positiveCount) {
      return '消极';
    } else {
      return '中性';
    }
  }

  int _calculateAverageSentenceLength(String text) {
    final sentences =
        text.split(RegExp(r'[。！？；\n]')).where((s) => s.trim().isNotEmpty);
    if (sentences.isEmpty) return 0;

    final totalLength =
        sentences.map((s) => s.trim().length).reduce((a, b) => a + b);
    return (totalLength / sentences.length).round();
  }

  double _calculateFillerWordRatio(
      String text, List<HesitationWordInfo> hesitations) {
    if (text.isEmpty) return 0;
    return (hesitations.length / text.length * 100);
  }

  Future<List<VoiceDiaryRecord>> getAllRecords() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final recordsJson = prefs.getString(_diaryRecordsKey);
      if (recordsJson == null) return [];

      final List<dynamic> recordsList = jsonDecode(recordsJson);
      return recordsList
          .map((json) => VoiceDiaryRecord.fromJson(json))
          .toList();
    } catch (e) {
      print('获取记录失败: $e');
      return [];
    }
  }

  Future<void> saveRecord(VoiceDiaryRecord record) async {
    try {
      final records = await getAllRecords();
      records.insert(0, record);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _diaryRecordsKey,
        jsonEncode(records.map((r) => r.toJson()).toList()),
      );

      await prefs.setString(
          _lastRecordingDateKey, DateTime.now().toIso8601String());
    } catch (e) {
      print('保存记录失败: $e');
    }
  }

  Future<bool> shouldRecordThisWeek() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastDateStr = prefs.getString(_lastRecordingDateKey);
      if (lastDateStr == null) return true;

      final lastDate = DateTime.parse(lastDateStr);
      final now = DateTime.now();
      final difference = now.difference(lastDate).inDays;

      return difference >= 7;
    } catch (e) {
      return true;
    }
  }

  Future<void> setWeeklyReminder(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_weeklyReminderKey, enabled);
  }

  Future<bool> isWeeklyReminderEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_weeklyReminderKey) ?? false;
  }

  bool get isRecording => _isRecording;
  bool get isPlaying => _isPlaying;
  String get currentTranscription => _currentTranscription;
  bool get speechEnabled => _speechEnabled;

  void dispose() {
    _recorder?.closeRecorder();
    _player?.closePlayer();
    _speechToText?.stop();
  }
}

class HesitationWordInfo {
  final String word;
  final int position;
  final String context;

  HesitationWordInfo({
    required this.word,
    required this.position,
    required this.context,
  });

  Map<String, dynamic> toJson() => {
        'word': word,
        'position': position,
        'context': context,
      };

  factory HesitationWordInfo.fromJson(Map<String, dynamic> json) {
    return HesitationWordInfo(
      word: json['word'] ?? '',
      position: json['position'] ?? 0,
      context: json['context'] ?? '',
    );
  }
}

class VoiceDiaryRecord {
  final int id;
  final String audioPath;
  final String transcription;
  final double logicScore;
  final String emotion;
  final List<HesitationWordInfo> hesitationWords;
  final DateTime recordingDate;
  final int averageSentenceLength;
  final double fillerWordRatio;

  VoiceDiaryRecord({
    required this.id,
    required this.audioPath,
    required this.transcription,
    required this.logicScore,
    required this.emotion,
    required this.hesitationWords,
    required this.recordingDate,
    required this.averageSentenceLength,
    required this.fillerWordRatio,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'audioPath': audioPath,
        'transcription': transcription,
        'logicScore': logicScore,
        'emotion': emotion,
        'hesitationWords': hesitationWords.map((w) => w.toJson()).toList(),
        'recordingDate': recordingDate.toIso8601String(),
        'averageSentenceLength': averageSentenceLength,
        'fillerWordRatio': fillerWordRatio,
      };

  factory VoiceDiaryRecord.fromJson(Map<String, dynamic> json) {
    return VoiceDiaryRecord(
      id: json['id'] ?? 0,
      audioPath: json['audioPath'] ?? '',
      transcription: json['transcription'] ?? '',
      logicScore: (json['logicScore'] ?? 0).toDouble(),
      emotion: json['emotion'] ?? '中性',
      hesitationWords: (json['hesitationWords'] as List<dynamic>?)
              ?.map((w) => HesitationWordInfo.fromJson(w))
              .toList() ??
          [],
      recordingDate: DateTime.parse(json['recordingDate']),
      averageSentenceLength: json['averageSentenceLength'] ?? 0,
      fillerWordRatio: (json['fillerWordRatio'] ?? 0).toDouble(),
    );
  }
}