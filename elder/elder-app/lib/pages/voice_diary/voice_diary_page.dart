import 'package:flutter/material.dart';
import 'package:elder_app/services/voice_diary_service.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';

class VoiceDiaryPage extends StatefulWidget {
  const VoiceDiaryPage({Key? key}) : super(key: key);

  @override
  _VoiceDiaryPageState createState() => _VoiceDiaryPageState();
}

class _VoiceDiaryPageState extends State<VoiceDiaryPage> {
  late VoiceDiaryService _voiceService;
  bool _isRecording = false;
  bool _isAnalyzing = false;
  bool _isLoading = true;
  List<VoiceDiaryRecord> _records = [];
  bool _showWeeklyOption = false;
  bool _weeklyReminderEnabled = false;
  String _currentTranscription = '';
  String? _serviceError;

  @override
  void initState() {
    super.initState();
    _voiceService = VoiceDiaryService();
    _initializeService();
  }

  Future<void> _initializeService() async {
    try {
      await _voiceService.initialize();
      _voiceService.setTranscriptionUpdateCallback((transcription) {
        if (mounted) {
          setState(() {
            _currentTranscription = transcription;
          });
        }
      });
      final records = await _voiceService.getAllRecords();
      final weeklyEnabled = await _voiceService.isWeeklyReminderEnabled();

      if (mounted) {
        setState(() {
          _records = records;
          _weeklyReminderEnabled = weeklyEnabled;
          _isLoading = false;
          _serviceError = _voiceService.lastError;
        });
      }
    } catch (e) {
      print('初始化失败: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _serviceError = '初始化失败: $e';
        });
      }
    }
  }

  Future<bool> _requestMicrophonePermission() async {
    final status = await Permission.microphone.request();
    return status == PermissionStatus.granted;
  }

  Future<void> _startRecording() async {
    if (!_voiceService.isInitialized) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('录音服务未初始化，请重启应用'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    final hasPermission = await _requestMicrophonePermission();
    if (!hasPermission) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('请授予麦克风权限以使用语音日记功能'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    setState(() {
      _isRecording = true;
      _currentTranscription = '';
    });

    bool success = await _voiceService.startRecording();
    if (!success && mounted) {
      setState(() {
        _isRecording = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_voiceService.lastError ?? '录音启动失败'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _stopRecording() async {
    setState(() {
      _isRecording = false;
      _isAnalyzing = true;
    });

    final record = await _voiceService.stopRecording();

    if (record != null) {
      await _voiceService.saveRecord(record);

      if (mounted) {
        setState(() {
          _records.insert(0, record);
          _isAnalyzing = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('语音日记已保存'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } else {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });

        if (_voiceService.lastError != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_voiceService.lastError!),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _toggleWeeklyReminder(bool value) async {
    await _voiceService.setWeeklyReminder(value);
    setState(() {
      _weeklyReminderEnabled = value;
    });
  }

  @override
  void dispose() {
    _voiceService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text(
          '语音日记',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF4A90E2),
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(_showWeeklyOption ? Icons.close : Icons.settings),
            iconSize: 28,
            onPressed: () {
              setState(() {
                _showWeeklyOption = !_showWeeklyOption;
              });
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _serviceError != null
              ? _buildErrorScreen()
              : SafeArea(
                  child: Column(
                    children: [
                      if (_showWeeklyOption) _buildWeeklyOptionCard(),
                      _buildRecordingSection(),
                      const SizedBox(height: 16),
                      _buildHistoryTrendChart(),
                      Expanded(child: _buildRecordsList()),
                    ],
                  ),
                ),
    );
  }

  Widget _buildErrorScreen() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.mic_off,
              size: 80,
              color: Colors.red,
            ),
            const SizedBox(height: 24),
            const Text(
              '录音功能不可用',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _serviceError ?? '未知错误',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: Color(0xFF666666),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _serviceError = null;
                });
                _initializeService();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4A90E2),
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: const Text(
                '重试',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              '请确保已授予麦克风权限',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF999999),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyOptionCard() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '📅 每周提醒设置',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            '开启后，系统将每周提醒您录制一次语音日记',
            style: TextStyle(
              fontSize: 16,
              color: Color(0xFF666666),
            ),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text(
              '启用每周提醒',
              style: TextStyle(fontSize: 18),
            ),
            subtitle: Text(
              _weeklyReminderEnabled ? '已开启' : '已关闭',
              style: TextStyle(
                fontSize: 14,
                color: _weeklyReminderEnabled ? Colors.green : Colors.grey,
              ),
            ),
            value: _weeklyReminderEnabled,
            onChanged: _toggleWeeklyReminder,
            activeColor: const Color(0xFF4A90E2),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordingSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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
          const Text(
            '🎤 录制语音日记',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _isRecording ? '正在录音，请说话...' : '点击按钮开始录音',
            style: const TextStyle(
              fontSize: 18,
              color: Color(0xFF666666),
            ),
          ),
          const SizedBox(height: 24),

          // 实时转文字显示
          if (_isRecording && _currentTranscription.isNotEmpty) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F7FA),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE0E0E0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '📝 实时转写',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF333333),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _currentTranscription,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Color(0xFF666666),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],

          GestureDetector(
            onTap: () {
              if (_isRecording) {
                _stopRecording();
              } else {
                _startRecording();
              }
            },
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: _isRecording ? Colors.red : const Color(0xFF4A90E2),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (_isRecording ? Colors.red : const Color(0xFF4A90E2))
                        .withOpacity(0.3),
                    spreadRadius: 8,
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Center(
                child: _isAnalyzing
                    ? const SizedBox(
                        width: 48,
                        height: 48,
                        child: CircularProgressIndicator(
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                          strokeWidth: 4,
                        ),
                      )
                    : Icon(
                        _isRecording ? Icons.stop : Icons.mic,
                        size: 56,
                        color: Colors.white,
                      ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_isRecording || _isAnalyzing)
            Text(
              _isAnalyzing ? '正在分析...' : '录音中...',
              style: TextStyle(
                fontSize: 18,
                color: _isRecording ? Colors.red : const Color(0xFF4A90E2),
                fontWeight: FontWeight.bold,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHistoryTrendChart() {
    if (_records.length < 2) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Text(
            '记录至少2条日记后可查看趋势图',
            style: TextStyle(fontSize: 16, color: Color(0xFF999999)),
          ),
        ),
      );
    }

    final recentRecords = _records.take(7).toList().reversed.toList();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '📊 趋势变化',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 150,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 25,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.grey.withOpacity(0.2),
                      strokeWidth: 1,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value.toInt().toString(),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF999999),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index >= 0 && index < recentRecords.length) {
                          final date = recentRecords[index].recordingDate;
                          return Text(
                            '${date.month}/${date.day}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Color(0xFF999999),
                            ),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minY: 0,
                maxY: 100,
                lineBarsData: [
                  LineChartBarData(
                    spots: recentRecords.asMap().entries.map((entry) {
                      return FlSpot(
                        entry.key.toDouble(),
                        entry.value.logicScore,
                      );
                    }).toList(),
                    isCurved: true,
                    color: const Color(0xFF4A90E2),
                    barWidth: 3,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 4,
                          color: const Color(0xFF4A90E2),
                          strokeWidth: 2,
                          strokeColor: Colors.white,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: const Color(0xFF4A90E2).withOpacity(0.1),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(
                  color: Color(0xFF4A90E2),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                '逻辑连贯性得分',
                style: TextStyle(fontSize: 14, color: Color(0xFF666666)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecordsList() {
    if (_records.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.mic_none,
              size: 64,
              color: Color(0xFFCCCCCC),
            ),
            SizedBox(height: 16),
            Text(
              '暂无语音日记',
              style: TextStyle(
                fontSize: 20,
                color: Color(0xFF999999),
              ),
            ),
            SizedBox(height: 8),
            Text(
              '点击上方按钮录制您的第一条日记',
              style: TextStyle(
                fontSize: 16,
                color: Color(0xFFCCCCCC),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _records.length,
      itemBuilder: (context, index) {
        final record = _records[index];
        return _buildRecordCard(record);
      },
    );
  }

  Widget _buildRecordCard(VoiceDiaryRecord record) {
    final dateFormat = DateFormat('yyyy年MM月dd日 HH:mm');

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Color(0xFF4A90E2),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  dateFormat.format(record.recordingDate),
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '📝 转写文本',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF333333),
                  ),
                ),
                const SizedBox(height: 8),
                _buildHighlightedText(record),
                const SizedBox(height: 16),
                _buildMetricsRow(record),
                if (record.hesitationWords.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _buildHesitationWordsChips(record),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightedText(VoiceDiaryRecord record) {
    if (record.transcription.isEmpty) {
      return const Text(
        '（无转写内容）',
        style: TextStyle(
          fontSize: 16,
          color: Color(0xFF999999),
          fontStyle: FontStyle.italic,
        ),
      );
    }

    final spans = <TextSpan>[];
    final text = record.transcription;
    final hesitationPositions = record.hesitationWords
        .map((w) => {'start': w.position, 'end': w.position + w.word.length})
        .toList();

    hesitationPositions
        .sort((a, b) => (a['start'] as int).compareTo(b['start'] as int));

    int currentIndex = 0;
    for (final pos in hesitationPositions) {
      if (pos['start']! > currentIndex) {
        spans.add(TextSpan(
          text: text.substring(currentIndex, pos['start']),
          style: const TextStyle(
            fontSize: 18,
            color: Color(0xFF333333),
            height: 1.6,
          ),
        ));
      }

      spans.add(TextSpan(
        text: text.substring(pos['start']!, pos['end']),
        style: const TextStyle(
          fontSize: 18,
          color: Color(0xFFF5A623),
          fontWeight: FontWeight.bold,
          backgroundColor: Color(0xFFFFF3E0),
          height: 1.6,
        ),
      ));

      currentIndex = pos['end']!;
    }

    if (currentIndex < text.length) {
      spans.add(TextSpan(
        text: text.substring(currentIndex),
        style: const TextStyle(
          fontSize: 18,
          color: Color(0xFF333333),
          height: 1.6,
        ),
      ));
    }

    return RichText(
      text: TextSpan(children: spans),
    );
  }

  Widget _buildMetricsRow(VoiceDiaryRecord record) {
    return Row(
      children: [
        _buildMetricBadge(
          '🧠 逻辑连贯性',
          '${record.logicScore.toInt()}分',
          record.logicScore >= 80
              ? Colors.green
              : record.logicScore >= 60
                  ? Colors.orange
                  : Colors.red,
        ),
        const SizedBox(width: 12),
        _buildMetricBadge(
          '💭 情感倾向',
          record.emotion,
          record.emotion == '积极'
              ? Colors.green
              : record.emotion == '消极'
                  ? Colors.red
                  : Colors.grey,
        ),
      ],
    );
  }

  Widget _buildMetricBadge(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHesitationWordsChips(VoiceDiaryRecord record) {
    final uniqueWords =
        record.hesitationWords.map((w) => w.word).toSet().toList();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        const Text(
          '⚠️ 犹豫词：',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFFF5A623),
          ),
        ),
        ...uniqueWords.map((word) {
          final count =
              record.hesitationWords.where((w) => w.word == word).length;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3E0),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF5A623)),
            ),
            child: Text(
              '$word ($count)',
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFFF5A623),
              ),
            ),
          );
        }),
      ],
    );
  }
}
