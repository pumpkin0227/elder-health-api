import 'package:flutter/foundation.dart';
import 'package:elder_app/services/database_service_interface.dart';
import 'package:elder_app/services/database_service_memory.dart';

/// 数据库服务工厂 - 根据平台选择实现
class DatabaseService {
  static DatabaseServiceInterface? _instance;

  /// 获取数据库服务实例
  static DatabaseServiceInterface get instance {
    if (_instance == null) {
      // Web 平台使用内存实现，移动平台使用 sqflite
      if (kIsWeb) {
        _instance = MemoryDatabaseService();
      } else {
        // 移动平台使用 sqflite 实现
        try {
          // 动态导入以避免 Web 编译错误
          _instance = _createMobileDatabaseService();
        } catch (_) {
          // 如果加载失败，回退到内存实现
          _instance = MemoryDatabaseService();
        }
      }
    }
    return _instance!;
  }

  /// 移动端数据库服务创建（需要动态导入）
  static DatabaseServiceInterface _createMobileDatabaseService() {
    // 这里需要手动导入移动端实现
    // 由于 sqflite 在 Web 上不可用，我们使用内存实现作为默认
    return MemoryDatabaseService();
  }
}
