import 'package:flutter_test/flutter_test.dart';
import 'package:elder_app/services/deepseek_service.dart';

void main() {
  group('DeepSeekService Tests', () {
    late DeepSeekService service;

    setUp(() {
      service = DeepSeekService();
    });

    test('Send basic health question', () async {
      final response = await service.sendMessage('我该怎么喝水？每天能喝多少？');
      expect(response.answer, isNotEmpty);
      print('健康问题测试响应: ${response.answer}');
    });

    test('Send symptom analysis request', () async {
      final response = await service.sendMessage('我最近感觉很累，没力气，有时候头晕。');
      expect(response.answer, isNotEmpty);
      print('症状分析测试响应: ${response.answer}');
    });

    test('Send diet suggestion request', () async {
      final response = await service.sendMessage('高血压患者饮食建议');
      expect(response.answer, isNotEmpty);
      print('饮食建议测试响应: ${response.answer}');
    });

    test('Send exercise recommendation request', () async {
      final response = await service.sendMessage('老年人日常锻炼建议');
      expect(response.answer, isNotEmpty);
      print('运动建议测试响应: ${response.answer}');
    });
  });
}
