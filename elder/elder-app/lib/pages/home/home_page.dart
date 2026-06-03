import 'dart:math';
import 'package:flutter/material.dart';
import 'package:elder_app/pages/ar_view/ar_gait_page.dart';
import 'package:elder_app/pages/health_management/health_management_page.dart';
import 'package:elder_app/pages/games/games_page.dart';
import 'package:elder_app/pages/voice_diary/voice_diary_page.dart';
import 'package:elder_app/pages/health_assistant/health_assistant_page.dart';
import 'package:elder_app/pages/health_assistant/settings_page.dart';
import 'package:elder_app/pages/auth/login_page.dart';
import 'package:elder_app/services/health_care_assistant.dart';
import 'package:elder_app/services/tts_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:permission_handler/permission_handler.dart';

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final HealthCareAssistant _assistant = HealthCareAssistant();
  final TtsService _ttsService = TtsService();
  bool _isGreeting = false;
  bool _isSpeaking = false;

  int _selectedIndex = 0;

  String _locationStatus = '获取位置中...';
  double _latitude = 0.0;
  double _longitude = 0.0;
  String _address = '未知位置';
  bool _isLocationLoading = false;
  PermissionStatus _permissionStatus = PermissionStatus.denied;
  bool _hasLocation = false;

  final List<Widget> _pages = [];

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 500), () {
      _initializeAndGreet();
    });
    _requestLocationPermission();
  }

  Future<void> _initializeAndGreet() async {
    setState(() {
      _isGreeting = true;
    });

    try {
      await _ttsService.initialize();
      final greeting = await _assistant.getMorningGreeting();
      await _ttsService.speak(greeting);
    } catch (e) {
      print('问候语获取错误: $e');
    } finally {
      setState(() {
        _isGreeting = false;
      });
    }
  }

  Future<void> _speak(String text) async {
    if (_isSpeaking) {
      await _ttsService.stop();
      setState(() => _isSpeaking = false);
      return;
    }

    setState(() => _isSpeaking = true);
    try {
      await _ttsService.speak(text);
    } catch (e) {
      print('语音播放错误: $e');
    } finally {
      setState(() => _isSpeaking = false);
    }
  }

  Future<void> _requestLocationPermission() async {
    setState(() {
      _isLocationLoading = true;
      _locationStatus = '请求权限中...';
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _locationStatus = '定位服务未开启';
          _address = '请在系统设置中开启定位服务';
        });
        return;
      }

      _permissionStatus = await Permission.locationWhenInUse.request();

      if (_permissionStatus == PermissionStatus.granted) {
        await _getCurrentLocation();
      } else if (_permissionStatus == PermissionStatus.denied) {
        setState(() {
          _locationStatus = '位置权限未授权';
          _address = '请在设置中开启位置权限';
        });
      } else if (_permissionStatus == PermissionStatus.permanentlyDenied) {
        setState(() {
          _locationStatus = '位置权限已拒绝';
          _address = '请在系统设置中开启位置权限';
        });
      }
    } catch (e) {
      setState(() {
        _locationStatus = '获取位置失败';
        _address = '错误: $e';
      });
    } finally {
      setState(() {
        _isLocationLoading = false;
      });
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _locationStatus = '定位中...';
    });

    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        _locationStatus = '定位成功';
        _hasLocation = true;
      });

      await _getAddressFromCoordinates(_latitude, _longitude);
    } catch (e) {
      setState(() {
        _locationStatus = '定位失败';
        _address = '无法获取位置信息';
      });
    }
  }

  Future<void> _getAddressFromCoordinates(double lat, double lng) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(lat, lng);

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        List<String> addressParts = [];
        if (place.administrativeArea != null) {
          addressParts.add(place.administrativeArea!);
        }
        if (place.locality != null) {
          addressParts.add(place.locality!);
        }
        if (place.subLocality != null) {
          addressParts.add(place.subLocality!);
        }
        setState(() {
          _address =
              addressParts.isNotEmpty ? addressParts.join(' · ') : '未知位置';
        });
      }
    } catch (e) {
      setState(() {
        _address = '位置坐标';
      });
    }
  }

  void _refreshLocation() {
    if (_permissionStatus == PermissionStatus.granted) {
      _getCurrentLocation();
    } else {
      _requestLocationPermission();
    }
  }

  void _navigateToSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SettingsPage()),
    );
  }

  void _showNotificationSettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('通知设置'),
        content: const Text('您可以在系统设置中管理通知权限。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  void _showSecuritySettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
  }

  void _showHelp() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('使用帮助'),
        content: const SingleChildScrollView(
          child: Text(
            '欢迎使用智能健康助手！\n\n'
            '1. 首页：查看问候语和快捷功能入口\n'
            '2. 快捷功能：访问AR步态分析、健康管理、认知训练等功能\n'
            '3. 健康贴士：获取每日健康建议\n'
            '4. 位置：查看当前位置信息\n'
            '5. 我的：管理个人信息和设置\n\n'
            '如有疑问，请联系客服支持。',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  void _showAbout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('关于'),
        content: const Text('智能健康助手 v1.0.0\n\n专为老年人设计的健康管理应用'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDF8F3),
      appBar: AppBar(
        title: Text(
          _getAppBarTitle(),
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF1E88E5),
        elevation: 4,
        toolbarHeight: 70,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: _buildPageContent(),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: _buildBottomNavigationBar(),
      ),
    );
  }

  String _getAppBarTitle() {
    switch (_selectedIndex) {
      case 0:
        return '智能健康助手';
      case 1:
        return '快捷功能';
      case 2:
        return '健康小贴士';
      case 3:
        return '当前位置';
      case 4:
        return '我的';
      default:
        return '智能健康助手';
    }
  }

  List<Widget> _buildPageContent() {
    switch (_selectedIndex) {
      case 0:
        return _buildHomeContent();
      case 1:
        return _buildQuickActionsContent();
      case 2:
        return _buildHealthTipsContent();
      case 3:
        return _buildLocationContent();
      case 4:
        return _buildProfileContent();
      default:
        return _buildHomeContent();
    }
  }

  List<Widget> _buildHomeContent() {
    return [
      const SizedBox(height: 24),
      _buildGreetingSection(),
      const SizedBox(height: 32),
    ];
  }

  List<Widget> _buildQuickActionsContent() {
    return [
      const SizedBox(height: 24),
      _buildQuickActionsFull(),
      const SizedBox(height: 32),
    ];
  }

  List<Widget> _buildHealthTipsContent() {
    return [
      const SizedBox(height: 24),
      _buildHealthTipsFull(),
      const SizedBox(height: 32),
    ];
  }

  List<Widget> _buildLocationContent() {
    return [
      const SizedBox(height: 24),
      _buildLocationCard(),
      const SizedBox(height: 32),
    ];
  }

  List<Widget> _buildProfileContent() {
    return [
      const SizedBox(height: 24),
      _buildProfileCard(),
      const SizedBox(height: 24),
      _buildSettingsCard(),
      const SizedBox(height: 32),
    ];
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.transparent,
        elevation: 0,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: const Color(0xFF1E88E5),
        unselectedItemColor: const Color(0xFF999999),
        selectedFontSize: 18,
        unselectedFontSize: 16,
        iconSize: 32,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: '首页',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.grid_view),
            label: '快捷功能',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.health_and_safety),
            label: '健康贴士',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.location_on),
            label: '位置',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: '我的',
          ),
        ],
      ),
    );
  }

  Widget _buildGreetingSection() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFF1E88E5),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            spreadRadius: 4,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            '您好！',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            '欢迎使用智能健康助手',
            style: TextStyle(
              fontSize: 22,
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: ElevatedButton(
                  onPressed: () => _speak('欢迎使用智能健康助手，今天天气很好，祝您身体健康！'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(0),
                    elevation: 8,
                    shadowColor: const Color(0xFF1E88E5).withOpacity(0.4),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ).copyWith(
                    overlayColor: MaterialStateProperty.resolveWith<Color?>(
                      (Set<MaterialState> states) {
                        if (states.contains(MaterialState.pressed)) {
                          return const Color(0xFF1E88E5).withOpacity(0.2);
                        }
                        return null;
                      },
                    ),
                  ),
                  child: AnimatedScale(
                    scale: _isSpeaking ? 1.1 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      _isSpeaking
                          ? Icons.pause_circle_filled
                          : Icons.play_circle_fill,
                      size: 36,
                      color: const Color(0xFF1E88E5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              AnimatedOpacity(
                opacity: _isSpeaking ? 0.7 : 1.0,
                duration: const Duration(milliseconds: 200),
                child: Text(
                  _isSpeaking ? '正在播放...' : '点击听问候',
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.15),
            spreadRadius: 4,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '快捷功能',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              TextButton(
                onPressed: () => _onItemTapped(1),
                child: const Text(
                  '查看全部',
                  style: TextStyle(
                    fontSize: 18,
                    color: Color(0xFF1E88E5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _buildActionButton(context, 'AR步态分析', Icons.camera_alt,
                  const ARGaitPage(), const Color(0xFFF5A623)),
              const SizedBox(width: 12),
              _buildActionButton(context, '健康管理', Icons.bar_chart,
                  const HealthManagementPage(), const Color(0xFF9013FE)),
              const SizedBox(width: 12),
              _buildActionButton(context, '认知训练', Icons.psychology,
                  const GamesPage(), const Color(0xFF00E676)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsFull() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.15),
            spreadRadius: 4,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '快捷功能',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _buildActionButton(context, 'AR步态分析', Icons.camera_alt,
                  const ARGaitPage(), const Color(0xFFF5A623)),
              const SizedBox(width: 12),
              _buildActionButton(context, '健康管理', Icons.bar_chart,
                  const HealthManagementPage(), const Color(0xFF9013FE)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildActionButton(context, '认知训练', Icons.psychology,
                  const GamesPage(), const Color(0xFF00E676)),
              const SizedBox(width: 12),
              _buildActionButton(context, '语音日记', Icons.mic,
                  const VoiceDiaryPage(), const Color(0xFF1E88E5)),
            ],
          ),
          const SizedBox(height: 16),
          _buildActionButtonFull(context, '健康助手', Icons.health_and_safety,
              const HealthAssistantPage(), const Color(0xFFE91E63)),
        ],
      ),
    );
  }

  Widget _buildHealthTipsPreview() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.15),
            spreadRadius: 4,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '健康小贴士',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              TextButton(
                onPressed: () => _onItemTapped(2),
                child: const Text(
                  '查看全部',
                  style: TextStyle(
                    fontSize: 18,
                    color: Color(0xFF1E88E5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildTipCard('保持规律的作息时间，充足的睡眠对健康至关重要。', Icons.access_time,
              const Color(0xFF1E88E5)),
          const SizedBox(height: 16),
          _buildTipCard('每天进行适量的运动，如散步、太极等，有助于保持身体活力。', Icons.fitness_center,
              const Color(0xFF4CAF50)),
        ],
      ),
    );
  }

  Widget _buildHealthTipsFull() {
    final dailyTips = _getDailyTips();
    final tipsText = dailyTips.asMap().entries.map((entry) {
      final index = entry.key + 1;
      final tip = entry.value['tip'];
      return '第${index}条，${tip}';
    }).join('');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.15),
            spreadRadius: 4,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '健康小贴士',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 48,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    _speak(tipsText);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50).withOpacity(0.1),
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(0),
                    elevation: 2,
                  ),
                  child: const Icon(
                    Icons.volume_up,
                    size: 26,
                    color: Color(0xFF4CAF50),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...dailyTips.map((tipData) => Column(
                children: [
                  _buildTipCard(
                    tipData['tip'],
                    tipData['icon'],
                    tipData['color'],
                  ),
                  const SizedBox(height: 16),
                ],
              )),
        ],
      ),
    );
  }

  Widget _buildLocationCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.15),
            spreadRadius: 4,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E88E5).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.location_on,
                    size: 28,
                    color: Color(0xFF1E88E5),
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Text(
                    '当前位置',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                ),
                _isLocationLoading
                    ? const SizedBox(
                        width: 32,
                        height: 32,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: Color(0xFF1E88E5),
                        ),
                      )
                    : SizedBox(
                        width: 56,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _refreshLocation,
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                const Color(0xFF1E88E5).withOpacity(0.1),
                            shape: const CircleBorder(),
                            padding: const EdgeInsets.all(0),
                          ),
                          child: const Icon(
                            Icons.refresh,
                            size: 26,
                            color: Color(0xFF1E88E5),
                          ),
                        ),
                      ),
              ],
            ),
          ),
          _hasLocation ? _buildMapSection() : _buildNoLocationSection(),
        ],
      ),
    );
  }

  Widget _buildMapSection() {
    return Column(
      children: [
        Container(
          height: 220,
          width: double.infinity,
          decoration: const BoxDecoration(
            color: Color(0xFFE3F2FD),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(24),
              bottomRight: Radius.circular(24),
            ),
          ),
          child: Stack(
            children: [
              _buildCustomMapBackground(),
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF5252),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.red.withOpacity(0.3),
                            spreadRadius: 8,
                            blurRadius: 16,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.location_pin,
                        size: 44,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '当前位置',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF333333),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      _address,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Text(
                      '定位成功',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF4CAF50),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.location_pin,
                    size: 20,
                    color: Color(0xFF1E88E5),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '纬度: ${_latitude.toStringAsFixed(4)}',
                    style: const TextStyle(
                      fontSize: 18,
                      color: Color(0xFF666666),
                    ),
                  ),
                  const SizedBox(width: 20),
                  const Icon(
                    Icons.navigation,
                    size: 20,
                    color: Color(0xFF1E88E5),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '经度: ${_longitude.toStringAsFixed(4)}',
                    style: const TextStyle(
                      fontSize: 18,
                      color: Color(0xFF666666),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNoLocationSection() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: const BoxDecoration(
        color: Color(0xFFF5F5F5),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: const Color(0xFF1E88E5).withOpacity(0.1),
              borderRadius: BorderRadius.circular(50),
            ),
            child: const Icon(
              Icons.map_outlined,
              size: 50,
              color: Color(0xFF1E88E5),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _address,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF666666),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFFF9800).withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              _locationStatus,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFFFF9800),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 56,
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _requestLocationPermission,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E88E5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                '重新获取位置',
                style: TextStyle(
                  fontSize: 20,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomMapBackground() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      child: CustomPaint(
        painter: MapBackgroundPainter(),
      ),
    );
  }

  Widget _buildProfileCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.15),
            spreadRadius: 4,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: const Color(0xFF1E88E5).withOpacity(0.1),
              borderRadius: BorderRadius.circular(60),
            ),
            child: const Icon(
              Icons.person,
              size: 60,
              color: Color(0xFF1E88E5),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            '老年用户',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'ID: 888888',
            style: TextStyle(
              fontSize: 18,
              color: Color(0xFF666666),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: ElevatedButton(
                  onPressed: () => _speak('您的健康状况良好，继续保持！'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E88E5).withOpacity(0.1),
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(0),
                  ),
                  child: const Icon(
                    Icons.volume_up,
                    size: 32,
                    color: Color(0xFF1E88E5),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              const Text(
                '点击听健康播报',
                style: TextStyle(
                  fontSize: 18,
                  color: Color(0xFF666666),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.15),
            spreadRadius: 4,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildSettingsItem(
              Icons.settings, '设置', '个性化设置', () => _navigateToSettings()),
          const SizedBox(height: 12),
          _buildSettingsItem(Icons.notifications, '通知', '消息提醒设置',
              () => _showNotificationSettings()),
          const SizedBox(height: 12),
          _buildSettingsItem(
              Icons.shield, '安全', '账号安全', () => _showSecuritySettings()),
          const SizedBox(height: 12),
          _buildSettingsItem(Icons.help, '帮助', '使用帮助', () => _showHelp()),
          const SizedBox(height: 12),
          _buildSettingsItem(Icons.info, '关于', '版本信息', () => _showAbout()),
        ],
      ),
    );
  }

  Widget _buildSettingsItem(
      IconData icon, String title, String description, VoidCallback onPressed) {
    return SizedBox(
      height: 72,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.centerLeft,
          elevation: 0,
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF1E88E5).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                size: 24,
                color: const Color(0xFF1E88E5),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Color(0xFF999999),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 28,
              color: Color(0xFF999999),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    String title,
    IconData icon,
    Widget page,
    Color color,
  ) {
    return Expanded(
      child: Container(
        height: 140,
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
        child: ElevatedButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => page),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.all(12),
            elevation: 0,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.4),
                      spreadRadius: 6,
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    icon,
                    size: 36,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtonFull(
    BuildContext context,
    String title,
    IconData icon,
    Widget page,
    Color color,
  ) {
    return Container(
      height: 140,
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
      child: ElevatedButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => page),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.all(12),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.4),
                    spreadRadius: 6,
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  icon,
                  size: 40,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 20),
            Text(
              title,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _healthTips = [
    {
      'tip': '保持规律的作息时间，充足的睡眠对健康至关重要。建议每晚11点前入睡，保证7-8小时的睡眠。',
      'icon': Icons.access_time,
      'color': const Color(0xFF1E88E5)
    },
    {
      'tip': '每天进行适量的运动，如散步、太极、广场舞等，有助于保持身体活力和关节灵活性。',
      'icon': Icons.fitness_center,
      'color': const Color(0xFF4CAF50)
    },
    {
      'tip': '保持均衡的饮食，多吃蔬菜水果，少吃油腻食物和甜食。每餐七分饱，细嚼慢咽更健康。',
      'icon': Icons.restaurant,
      'color': const Color(0xFFF5A623)
    },
    {
      'tip': '定期进行健康检查，及早发现和治疗潜在的健康问题。建议每年至少进行一次全面体检。',
      'icon': Icons.local_hospital,
      'color': const Color(0xFFE91E63)
    },
    {
      'tip': '多喝水，每天饮水量建议在1500-2000毫升左右。可以少量多次饮用，不要等到口渴才喝水。',
      'icon': Icons.water,
      'color': const Color(0xFF00BCD4)
    },
    {
      'tip': '保持积极乐观的心态，多与家人朋友交流沟通。培养兴趣爱好，丰富晚年生活。',
      'icon': Icons.emoji_emotions,
      'color': const Color(0xFF9C27B0)
    },
    {
      'tip': '注意保暖，根据天气变化及时增减衣物。特别是颈部、腰部和脚部的保暖尤为重要。',
      'icon': Icons.ac_unit,
      'color': const Color(0xFF607D8B)
    },
    {
      'tip': '适当晒太阳，每天15-20分钟的户外活动有助于维生素D的合成，促进钙的吸收。',
      'icon': Icons.wb_sunny,
      'color': const Color(0xFFFFC107)
    },
  ];

  List<Map<String, dynamic>> _getDailyTips() {
    final dayOfYear =
        DateTime.now().difference(DateTime(DateTime.now().year, 1, 1)).inDays;
    final shuffledTips = List<Map<String, dynamic>>.from(_healthTips);
    shuffledTips.shuffle(Random(dayOfYear));
    return shuffledTips.take(4).toList();
  }

  Widget _buildTipCard(String tip, IconData icon, Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.08),
            spreadRadius: 2,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: () => _speak(tip),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          alignment: Alignment.centerLeft,
          elevation: 0,
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.3),
                    spreadRadius: 4,
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  icon,
                  size: 28,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                tip,
                style: const TextStyle(
                  fontSize: 20,
                  color: Color(0xFF333333),
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
                softWrap: true,
                maxLines: null,
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 28,
              color: Color(0xFF1E88E5),
            ),
          ],
        ),
      ),
    );
  }
}

class MapBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF90CAF9)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    double gridSize = 35;

    for (double x = 0; x < size.width; x += gridSize) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        paint,
      );
    }

    for (double y = 0; y < size.height; y += gridSize) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        paint,
      );
    }

    final landmarkPaint = Paint()..color = const Color(0xFF64B5F6);

    canvas.drawCircle(
        Offset(size.width * 0.2, size.height * 0.3), 10, landmarkPaint);
    canvas.drawCircle(
        Offset(size.width * 0.8, size.height * 0.2), 8, landmarkPaint);
    canvas.drawCircle(
        Offset(size.width * 0.6, size.height * 0.7), 12, landmarkPaint);
    canvas.drawCircle(
        Offset(size.width * 0.3, size.height * 0.8), 9, landmarkPaint);
    canvas.drawCircle(
        Offset(size.width * 0.85, size.height * 0.6), 7, landmarkPaint);
    canvas.drawCircle(
        Offset(size.width * 0.15, size.height * 0.5), 8, landmarkPaint);

    final roadPaint = Paint()
      ..color = const Color(0xFFBBDEFB)
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(0, size.height * 0.5),
      Offset(size.width, size.height * 0.5),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.5, 0),
      Offset(size.width * 0.5, size.height),
      roadPaint,
    );
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) {
    return false;
  }
}
