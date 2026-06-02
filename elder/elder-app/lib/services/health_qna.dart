import 'data_storage.dart';

enum QuestionType {
  gait,
  general,
}

class HealthQnA {
  final DataStorage _dataStorage;

  HealthQnA({DataStorage? dataStorage})
      : _dataStorage = dataStorage ?? DataStorage();

  QuestionType classifyQuestion(String question) {
    final lowerQuestion = question.toLowerCase();

    if (lowerQuestion.contains('步态') ||
        lowerQuestion.contains('走路') ||
        lowerQuestion.contains('行走')) {
      return QuestionType.gait;
    }

    return QuestionType.general;
  }

  Future<String> answerQuestion(String question) async {
    final questionType = classifyQuestion(question);

    switch (questionType) {
      case QuestionType.gait:
        return await _answerGaitQuestion();
      case QuestionType.general:
        return _answerGeneralQuestion(question);
    }
  }

  Future<String> _answerGaitQuestion() async {
    final gaitRecords = await _dataStorage.getTodayGaitRecords();

    if (gaitRecords.isEmpty) {
      return '您今天还没有进行步态检测。建议您现在进行一次步态检测，我可以帮您分析走路姿势是否正常。';
    }

    final totalTests = gaitRecords.length;
    final normalCount = gaitRecords.where((r) => !r.isAbnormal).length;
    final abnormalCount = gaitRecords.where((r) => r.isAbnormal).length;
    final normalRate = (normalCount / totalTests) * 100;

    final avgRisk =
        gaitRecords.map((r) => r.riskProbability).reduce((a, b) => a + b) /
            totalTests;

    String response = '您今天一共进行了$totalTests次步态检测。';

    if (normalRate >= 80) {
      response += '步态正常率为${normalRate.toStringAsFixed(0)}%，总体表现良好。';
    } else if (normalRate >= 50) {
      response +=
          '步态正常率为${normalRate.toStringAsFixed(0)}%，略有波动。建议您适当休息，避免过度劳累。';
    } else {
      response += '步态正常率仅为${normalRate.toStringAsFixed(0)}%。';
      if (abnormalCount > 0) {
        final latestAbnormal = gaitRecords.lastWhere((r) => r.isAbnormal,
            orElse: () => gaitRecords.last);
        response +=
            '最近一次检测到步态异常，风险概率为${(latestAbnormal.riskProbability * 100).toStringAsFixed(0)}%。';
      }
      response += '建议您减少活动量，多做腿部放松练习。';
    }

    if (avgRisk > 0.5) {
      response += '近期行走时需注意安全，最好有家人陪同。';
    }

    return response;
  }

  String _answerGeneralQuestion(String question) {
    final lowerQuestion = question.toLowerCase();

    if (lowerQuestion.contains('你好') || lowerQuestion.contains('您好')) {
      return '您好！我是您的健康AI管家。有什么可以帮您的吗？您可以问我关于步态检测的问题。';
    }

    if (lowerQuestion.contains('谢谢')) {
      return '不客气！帮助您保持健康是我的职责。如果您有任何问题，随时问我。';
    }

    if (lowerQuestion.contains('帮助') || lowerQuestion.contains('怎么用')) {
      return '我可以帮您查看健康数据、回答健康问题。您可以问我："我的步态怎么样？"等。我还会主动提醒您注意健康。';
    }

    return '抱歉，我不太理解您的问题。您可以问我："我的步态怎么样？"，我会尽力回答。';
  }
}
