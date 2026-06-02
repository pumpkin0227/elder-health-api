import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:elder_app/models/gait_model.dart';
import 'package:elder_app/services/gait_report_service.dart';
import 'package:elder_app/pages/health_management/gait_summary_page.dart';

class ARGaitPage extends StatefulWidget {
  const ARGaitPage({Key? key}) : super(key: key);

  @override
  _ARGaitPageState createState() => _ARGaitPageState();
}

class _ARGaitPageState extends State<ARGaitPage> {
  final GaitReportService _reportService = GaitReportService();
  String _status = '准备就绪';
  XFile? _selectedVideoFile;
  bool _isUploading = false;
  bool _isProcessing = false;
  double _uploadProgress = 0.0;
  String? _currentTaskId;
  GaitAnalysisResult? _analysisResult;
  List<GaitAnalysisResult> _historyReports = [];
  bool _showHistory = false;

  @override
  void initState() {
    super.initState();
    _loadHistoryReports();
  }

  Future<void> _loadHistoryReports() async {
    try {
      List<GaitAnalysisResult> reports = await _reportService.getReports();
      if (mounted) {
        setState(() {
          _historyReports = reports;
        });
      }
    } catch (e) {
      print('加载历史报告失败: $e');
    }
  }

  Future<void> _selectVideo() async {
    final ImagePicker picker = ImagePicker();
    final XFile? video = await picker.pickVideo(source: ImageSource.gallery);

    if (video != null) {
      setState(() {
        _selectedVideoFile = video;
        _status = '已选择视频: ${video.name}';
      });
    }
  }

  Future<void> _uploadVideo() async {
    if (_selectedVideoFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先选择视频')),
      );
      return;
    }

    setState(() {
      _isUploading = true;
      _uploadProgress = 0.0;
      _status = '正在上传...';
    });

    try {
      final uri = Uri.parse(
          'http://10.0.2.2:8080/api/elder/gait/video/upload?elder_id=elder001');
      final request = http.MultipartRequest('POST', uri);

      final bytes = await _selectedVideoFile!.readAsBytes();
      final filename = _selectedVideoFile!.name;

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: filename,
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        print('上传响应: ${response.body}');
        var jsonResponse = jsonDecode(response.body);

        setState(() {
          _isUploading = false;
          _isProcessing = true;
          _currentTaskId = jsonResponse['task_id'];
          _status = '视频上传成功，正在分析中...';
        });

        _pollTaskStatus(_currentTaskId!);
      } else {
        print('上传失败状态码: ${response.statusCode}, 响应: ${response.body}');
        setState(() {
          _isUploading = false;
          _status = '上传失败';
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('视频上传失败: ${response.statusCode}')),
          );
        }
      }
    } catch (e) {
      print('上传异常: $e');
      setState(() {
        _isUploading = false;
        _status = '上传失败';
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('上传失败: $e')),
        );
      }
    }
  }

  Future<void> _pollTaskStatus(String taskId) async {
    const interval = Duration(seconds: 3);
    const maxAttempts = 20;
    int attempts = 0;

    while (_isProcessing && attempts < maxAttempts) {
      attempts++;

      try {
        var response = await http.get(
          Uri.parse('http://10.0.2.2:8081/api/elder/gait/task/$taskId'),
          headers: {'Connection': 'keep-alive'},
        ).timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          var jsonResponse = jsonDecode(response.body);
          String status = jsonResponse['status'];

          setState(() {
            if (status == 'completed') {
              _isProcessing = false;
              _status = '分析完成';
              _analysisResult = GaitAnalysisResult(
                stepLength: jsonResponse['result']['stepLength'],
                stepFrequency: jsonResponse['result']['stepFrequency'],
                stepWidth: jsonResponse['result']['stepWidth'],
                symmetry: jsonResponse['result']['symmetry'],
                armSwing: jsonResponse['result']['armSwing'],
                gaitCycle: jsonResponse['result']['gaitCycle'],
                abnormalities:
                    List<String>.from(jsonResponse['result']['abnormalities']),
                riskScore: jsonResponse['result']['riskScore'],
                timestamp: jsonResponse['result']['timestamp'],
                suggestions:
                    List<String>.from(jsonResponse['result']['suggestions']),
              );
              _loadHistoryReports();
            } else if (status == 'failed') {
              _isProcessing = false;
              _status = '分析失败';
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(
                          '分析失败: ${jsonResponse['error_message'] ?? '未知错误'}')),
                );
              }
            } else if (status == 'processing') {
              _status = '正在分析中... ($attempts/$maxAttempts)';
            } else if (status == 'pending') {
              _status = '等待分析中... ($attempts/$maxAttempts)';
            }
          });
        } else {
          print('查询任务状态失败，状态码: ${response.statusCode}');
          if (response.statusCode == 404) {
            setState(() {
              _isProcessing = false;
              _status = '分析失败';
            });
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('任务不存在')),
              );
            }
            break;
          }
        }
      } catch (e) {
        print('查询任务状态失败: $e');

        if (e is http.ClientException || e.toString().contains('timeout')) {
          if (attempts >= maxAttempts) {
            setState(() {
              _isProcessing = false;
              _status = '分析超时';
            });
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('分析超时，请重试')),
              );
            }
          }
        } else {
          if (attempts >= maxAttempts) {
            setState(() {
              _isProcessing = false;
              _status = '分析失败';
            });
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('分析失败: $e')),
              );
            }
          }
        }
      }

      if (_isProcessing) {
        await Future.delayed(interval);
      }
    }

    if (_isProcessing && attempts >= maxAttempts) {
      setState(() {
        _isProcessing = false;
        _status = '分析超时';
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('分析超时，请检查网络或稍后重试')),
        );
      }
    }
  }

  String _getProfessionalAdvice(GaitAnalysisResult result) {
    if (result.riskScore < 30) {
      return '步态分析结果正常，建议保持规律的行走锻炼，维持良好的身体状态。';
    } else if (result.riskScore < 60) {
      return '存在轻度步态异常，建议进行针对性的康复训练，如平衡训练和下肢力量训练，定期复查。';
    } else {
      return '存在中度步态异常，建议咨询专业医生或康复治疗师，制定个性化的康复方案，加强日常监测。';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('AR步态分析'),
        centerTitle: true,
        backgroundColor: const Color(0xFFF5A623),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 32),
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color:
                      _selectedVideoFile != null ? Colors.blue : Colors.green,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      spreadRadius: 2,
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    _selectedVideoFile != null
                        ? Icons.video_file
                        : Icons.video_library,
                    size: 64,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _status,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Text(
                '上传走路视频进行步态分析\n系统将分析您的行走姿态',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF666666),
                ),
              ),
              const SizedBox(height: 32),
              if (_isUploading)
                Container(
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
                    children: [
                      const LinearProgressIndicator(
                        backgroundColor: Colors.grey,
                        color: Color(0xFFF5A623),
                      ),
                      const SizedBox(height: 8),
                      const Text('正在上传视频...'),
                    ],
                  ),
                ),
              if (_isProcessing)
                Container(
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
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      CircularProgressIndicator(color: Color(0xFFF5A623)),
                      SizedBox(width: 16),
                      Text('正在分析步态数据...'),
                    ],
                  ),
                ),
              const SizedBox(height: 32),
              Container(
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
                      '使用说明',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF333333),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildInfoItem('1. 点击"选择视频"按钮'),
                    _buildInfoItem('2. 从相册选择走路视频（10-30秒）'),
                    _buildInfoItem('3. 点击"开始分析"上传视频'),
                    _buildInfoItem('4. 等待系统分析并查看结果'),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        '步态分析可检测行走姿势异常、平衡问题、步幅异常等，为您的健康提供参考建议。',
                        style: TextStyle(
                          color: Colors.blue,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!_isUploading && !_isProcessing)
                    ElevatedButton(
                      onPressed: _selectVideo,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[200],
                        foregroundColor: const Color(0xFF333333),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: const Text(
                        '选择视频',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  const SizedBox(width: 16),
                  if (!_isUploading && !_isProcessing)
                    ElevatedButton(
                      onPressed:
                          _selectedVideoFile != null ? _uploadVideo : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _selectedVideoFile != null
                            ? const Color(0xFFF5A623)
                            : Colors.grey,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 48, vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: const Text(
                        '开始分析',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 32),
              if (_analysisResult != null)
                Container(
                  width: double.infinity,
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
                        '分析结果',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF333333),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildMetricItem('步幅',
                              '${_analysisResult!.stepLength.toStringAsFixed(1)} cm'),
                          _buildMetricItem('步频',
                              '${_analysisResult!.stepFrequency.toStringAsFixed(0)} 步/分钟'),
                          _buildMetricItem('对称性',
                              '${_analysisResult!.symmetry.toStringAsFixed(0)}%'),
                          _buildMetricItem(
                              '风险评分', '${_analysisResult!.riskScore} 分'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_analysisResult!.abnormalities.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '检测到的异常:',
                                style: TextStyle(
                                  color: Colors.orange,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ..._analysisResult!.abnormalities
                                  .map((abnormality) => Text(
                                        '- $abnormality',
                                        style: const TextStyle(
                                          color: Colors.orange,
                                          fontSize: 14,
                                        ),
                                      )),
                            ],
                          ),
                        ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '专业建议:',
                              style: TextStyle(
                                color: Colors.blue,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ..._analysisResult!.suggestions
                                .map((suggestion) => Text(
                                      '- $suggestion',
                                      style: const TextStyle(
                                        color: Colors.blue,
                                        fontSize: 14,
                                        height: 1.5,
                                      ),
                                    )),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => GaitSummaryPage(report: _analysisResult!),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4A90E2),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.description, size: 20),
                            SizedBox(width: 10),
                            Text(
                              '查看完整总结报告',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 32),
              if (_historyReports.isNotEmpty)
                Column(
                  children: [
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _showHistory = !_showHistory;
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFFF5A623),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 32, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                          side: const BorderSide(color: Color(0xFFF5A623)),
                        ),
                      ),
                      child: Text(
                        _showHistory
                            ? '隐藏历史记录'
                            : '查看历史记录 (${_historyReports.length})',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (_showHistory)
                      ..._historyReports
                          .map((report) => _buildHistoryItem(report)),
                  ],
                ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Color(0xFFF5A623),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF666666),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricItem(String title, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF999999),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Color(0xFF333333),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryItem(GaitAnalysisResult report) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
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
            '历史分析记录',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildMetricItem(
                  '步幅', '${report.stepLength.toStringAsFixed(1)} cm'),
              _buildMetricItem(
                  '步频', '${report.stepFrequency.toStringAsFixed(0)} 步/分钟'),
              _buildMetricItem('对称性', '${report.symmetry.toStringAsFixed(0)}%'),
              _buildMetricItem('风险评分', '${report.riskScore} 分'),
            ],
          ),
        ],
      ),
    );
  }
}