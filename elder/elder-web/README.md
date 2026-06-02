# 老人端WebView集成指南

## 📂 文件位置

HTML页面已创建在：
```
elder/elder-web/
├── index.html                    # 首页导航
├── socratic/
│   └── index.html              # 健康问诊
└── companion/
    └── index.html              # 虚拟共走伙伴
```

## 🚀 Flutter端集成步骤

### 1. 添加依赖

在 `elder-app/pubspec.yaml` 中添加：
```yaml
dependencies:
  webview_flutter: ^4.0.0
  path_provider: ^2.0.0
```

### 2. 复制资源文件

将 `elder-web` 文件夹复制到：
```
elder-app/assets/html/
```

然后在 `pubspec.yaml` 中配置资源：
```yaml
flutter:
  assets:
    - assets/html/
    - assets/html/socratic/
    - assets/html/companion/
```

### 3. 创建WebView页面

创建新文件 `elder-app/lib/pages/webview_page.dart`：

```dart
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'dart:convert';

class WebViewPage extends StatefulWidget {
  final String page; // 'home', 'socratic', 'companion'
  
  const WebViewPage({super.key, this.page = 'home'});

  @override
  State<WebViewPage> createState() => _WebViewPageState();
}

class _WebViewPageState extends State<WebViewPage> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initWebView();
  }

  Future<void> _initWebView() async {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            setState(() {
              _isLoading = false;
            });
          },
          onPageStarted: (_) {
            setState(() {
              _isLoading = true;
            });
          },
        ),
      )
      ..addJavaScriptChannel(
        'FlutterBridge',
        onMessageReceived: (JavaScriptMessage message) {
          _handleMessage(message.message);
        },
      );

    await _loadHtml();
  }

  Future<void> _loadHtml() async {
    String htmlPath;
    switch (widget.page) {
      case 'socratic':
        htmlPath = 'assets/html/socratic/index.html';
        break;
      case 'companion':
        htmlPath = 'assets/html/companion/index.html';
        break;
      default:
        htmlPath = 'assets/html/index.html';
    }

    final htmlContent = await rootBundle.loadString(htmlPath);
    final contentBase64 = base64Encode(const Utf8Encoder().convert(htmlContent));
    await _controller.loadRequest(
      Uri.dataFromString(
        htmlContent,
        mimeType: 'text/html',
        encoding: Encoding.getByName('utf-8'),
      ),
    );
  }

  void _handleMessage(String message) {
    print('收到JS消息: $message');
    // 处理来自HTML的消息
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.page == 'home' 
          ? null 
          : AppBar(
              title: Text(_getTitle()),
              backgroundColor: Theme.of(context).primaryColor,
            ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(),
            ),
        ],
      ),
    );
  }

  String _getTitle() {
    switch (widget.page) {
      case 'socratic':
        return '健康问诊';
      case 'companion':
        return '虚拟共走伙伴';
      default:
        return '首页';
    }
  }
}
```

### 4. 更新首页菜单

在现有首页中添加导航入口，修改 `elder-app/lib/pages/home/home_page.dart`：

```dart
List<Widget> _buildMenuGrid() {
  return [
    _buildMenuCard(
      icon: Icons.medical_services,
      title: '健康问诊',
      description: '智能健康咨询',
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const WebViewPage(page: 'socratic'),
          ),
        );
      },
    ),
    _buildMenuCard(
      icon: Icons.directions_walk,
      title: '虚拟共走伙伴',
      description: '运动伴侣',
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const WebViewPage(page: 'companion'),
          ),
        );
      },
    ),
    // 其他菜单项...
  ];
}
```

## 📱 使用说明

### 1. 在浏览器中直接测试

```bash
cd elder/elder-web
# 直接用浏览器打开 index.html
```

### 2. 在Flutter中测试

```bash
cd elder/elder-app
flutter pub get
flutter run
```

## 🔧 配置说明

### API地址配置

如果后端地址不是 `localhost:8000`，修改HTML文件中的API地址：

```javascript
const API_BASE = 'http://your-backend-ip:8000/api';
```

### 跨域问题

开发时可能遇到CORS问题，可临时禁用浏览器安全策略测试。

## 🎨 页面功能说明

### 首页 (index.html)
- 用户信息展示
- 快捷功能入口
- 今日状态概览
- 最新提醒

### 健康问诊 (socratic/index.html)
- 症状咨询入口
- 智能医生聊天
- 快捷问题模板
- 问诊历史记录

### 虚拟共走伙伴 (companion/index.html)
- 角色选择与解锁
- 场景切换
- 步数记录
- 趋势图表
- 设置面板

## 📋 注意事项

1. **资源文件**：确保所有HTML文件都正确复制到assets目录
2. **权限配置**：Android/iOS需要网络权限
3. **数据同步**：HTML使用localStorage存储，Flutter端也可同步访问
4. **性能优化**：首次加载可能稍慢，后续会缓存

## 🎯 下一步建议

1. 将HTML功能逐步迁移到Flutter原生实现
2. 添加离线数据同步机制
3. 优化页面加载速度
4. 添加更多功能入口