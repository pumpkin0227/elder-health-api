import 'dart:async';
import 'package:http/http.dart' as http;
import 'dart:convert';

class GameService {
  final String _baseUrl = 'http://localhost:8081/api/elder';

  // 上传记忆配对游戏数据
  Future<Map<String, dynamic>> uploadMemoryGameData({
    required String elderId,
    required int totalTimeMs,
    required int wrongAttempts,
    required int pairsMatched,
  }) async {
    final url = Uri.parse('$_baseUrl/game/memory');
    final body = {
      'elder_id': elderId,
      'total_time_ms': totalTimeMs,
      'wrong_attempts': wrongAttempts,
      'pairs_matched': pairsMatched,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to upload memory game data');
      }
    } catch (e) {
      print('Error uploading memory game data: $e');
      // 模拟返回结果
      return {
        'score': 75,
        'level': '良好',
        'suggestions': ['建议每天进行10分钟记忆训练'],
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };
    }
  }

  // 上传反应测试游戏数据
  Future<Map<String, dynamic>> uploadReactionGameData({
    required String elderId,
    required List<int> reactionTimesMs,
    required int avgReactionTimeMs,
    required int prematureCount,
    required int validAttempts,
  }) async {
    final url = Uri.parse('$_baseUrl/game/reaction');
    final body = {
      'elder_id': elderId,
      'reaction_times_ms': reactionTimesMs,
      'avg_reaction_time_ms': avgReactionTimeMs,
      'premature_count': prematureCount,
      'valid_attempts': validAttempts,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to upload reaction game data');
      }
    } catch (e) {
      print('Error uploading reaction game data: $e');
      // 模拟返回结果
      return {
        'score': 65,
        'level': '一般',
        'suggestions': ['建议进行反应速度训练'],
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };
    }
  }

  // 分析游戏数据
  Future<Map<String, dynamic>> analyzeGameData(
      Map<String, dynamic> gameData) async {
    // 模拟分析过程
    await Future.delayed(const Duration(seconds: 1));

    // 生成分析结果
    return {
      'score': gameData['score'] ?? 70,
      'level': gameData['level'] ?? '良好',
      'suggestions': gameData['suggestions'] ?? ['建议继续保持练习'],
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };
  }
}
