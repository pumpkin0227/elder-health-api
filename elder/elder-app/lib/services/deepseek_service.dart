import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:elder_app/services/database_service.dart';
import 'package:elder_app/models/user_profile.dart';
import 'package:elder_app/models/chat_message.dart';

class ChatResponse {
  final String conversationId;
  final String answer;
  final String intent;
  final Map<String, dynamic> entities;
  final double confidence;
  final List<String> sources;
  final String? warningLevel;
  final String? nextQuestion;

  ChatResponse({
    required this.conversationId,
    required this.answer,
    required this.intent,
    required this.entities,
    required this.confidence,
    required this.sources,
    this.warningLevel,
    this.nextQuestion,
  });

  factory ChatResponse.fromJson(Map<String, dynamic> json) {
    return ChatResponse(
      conversationId: json['conversation_id'],
      answer: json['answer'],
      intent: json['intent'],
      entities: Map<String, dynamic>.from(json['entities'] ?? {}),
      confidence: (json['confidence'] ?? 0.8).toDouble(),
      sources: List<String>.from(json['sources'] ?? []),
      warningLevel: json['warning_level'],
      nextQuestion: json['next_question'],
    );
  }
}

class DeepSeekService {
  static const String _backendUrl = 'http://10.0.2.2:8000';
  static const String _apiKey = 'sk-956a0f6f8e6e45039fbf28fdf2454c42';
  static const Duration _timeout = Duration(seconds: 30);
  static const bool _useMockData = false;

  static final DeepSeekService _instance = DeepSeekService._internal();
  factory DeepSeekService() => _instance;
  DeepSeekService._internal();

  UserProfile? _cachedProfile;
  List<ChatMessage> _conversationHistory = [];
  String? _currentConversationId;

  void setUserProfile(UserProfile? profile) {
    _cachedProfile = profile;
  }

  void setHistory(List<ChatMessage> history) {
    _conversationHistory = List.from(history);
  }

  Future<void> init() async {
    try {
      _cachedProfile = await DatabaseService.instance.getUserProfile();
      _conversationHistory =
          await DatabaseService.instance.getRecentMessages(limit: 10);
    } catch (e) {
      debugPrint('DeepSeekService init error: $e');
    }
  }

  Future<ChatResponse> sendMessage(String message) async {
    await init();

    final userMessage = ChatMessage(
      role: 'user',
      content: message,
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );
    _conversationHistory.add(userMessage);
    await DatabaseService.instance.saveChatMessage(userMessage);

    ChatResponse response;

    if (_useMockData) {
      response = ChatResponse(
        conversationId: _currentConversationId ?? 'local_session',
        answer: _getSmartResponse(message),
        intent: _detectIntent(message),
        entities: _extractEntities(message),
        confidence: 0.85,
        sources: ['内部健康知识库'],
      );
    } else {
      try {
        response = await _callBackendApi(message);
        _currentConversationId = response.conversationId;
      } catch (e) {
        debugPrint('Backend API call failed, falling back to mock: $e');
        response = ChatResponse(
          conversationId: _currentConversationId ?? 'local_session',
          answer: _getSmartResponse(message),
          intent: _detectIntent(message),
          entities: _extractEntities(message),
          confidence: 0.7,
          sources: ['本地知识库（离线模式）'],
        );
      }
    }

    final assistantMessage = ChatMessage(
      role: 'assistant',
      content: response.answer,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      intent: response.intent,
      confidence: response.confidence,
      sources: response.sources,
      warningLevel: response.warningLevel,
    );
    _conversationHistory.add(assistantMessage);
    await DatabaseService.instance.saveChatMessage(assistantMessage);

    if (_conversationHistory.length > 20) {
      _conversationHistory =
          _conversationHistory.skip(_conversationHistory.length - 20).toList();
    }

    return response;
  }

  Future<ChatResponse> _callBackendApi(String message) async {
    final userProfileData = _cachedProfile?.toJson() ?? {};

    final client = http.Client();

    try {
      final response = await client
          .post(
            Uri.parse('$_backendUrl/api/chat'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'user_id': _cachedProfile?.userId ?? 'default_user',
              'message': message,
              'conversation_id': _currentConversationId,
            }),
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        return ChatResponse.fromJson(jsonDecode(response.body));
      } else {
        throw Exception('Backend API error: ${response.statusCode}');
      }
    } finally {
      client.close();
    }
  }

  String _detectIntent(String message) {
    final messageLower = message.toLowerCase();

    if (messageLower.contains('吃') || messageLower.contains('饮食')) {
      return 'diet_advice';
    } else if (messageLower.contains('运动') || messageLower.contains('锻炼')) {
      return 'exercise_advice';
    } else if (messageLower.contains('症状') || messageLower.contains('不舒服')) {
      return 'symptom_check';
    } else if (messageLower.contains('药') || messageLower.contains('服药')) {
      return 'medication';
    } else if (messageLower.contains('你好') || messageLower.contains('您好')) {
      return 'greeting';
    } else if (messageLower.contains('谢谢') || messageLower.contains('感谢')) {
      return 'thanks';
    }

    return 'general';
  }

  Map<String, dynamic> _extractEntities(String message) {
    final entities = <String, dynamic>{};

    if (_cachedProfile != null) {
      entities['user_profile'] = _cachedProfile!.toJson();
    }

    final diseaseKeywords = [
      '高血压',
      '糖尿病',
      '骨质疏松',
      '心脏病',
      '中风',
      '贫血',
      '关节炎',
      '痛风'
    ];
    for (final disease in diseaseKeywords) {
      if (message.contains(disease)) {
        entities['disease'] = disease;
        break;
      }
    }

    return entities;
  }

  final List<String> _greetings = [
    '您好！我是您的专属健康智能管家，很高兴为您服务！请问有什么健康问题我可以帮助您解答的吗？',
    '你好呀！请问您有什么健康方面的问题想要咨询吗？',
    '您好！欢迎使用健康助手，请问我可以为您提供什么帮助？',
    '您好！很高兴见到您，请问今天有什么健康问题需要咨询吗？',
    '你好！我是您的健康小助手，随时为您解答健康疑问。',
  ];

  final List<String> _thanksResponses = [
    '不客气！能为您提供帮助是我的荣幸。如果还有其他问题，随时可以问我哦！',
    '不用谢！祝您身体健康，生活愉快！',
    '很高兴能帮到您！有任何健康问题随时再来咨询我。',
    '不客气！希望我的建议对您有帮助，祝您健康长寿！',
    '不用客气！如果您还有其他问题，欢迎随时再来问我。',
  ];

  final List<String> _generalResponses = [
    '感谢您的提问！关于健康问题，建议您咨询专业医生以获得准确的诊断。本建议仅供参考，不能替代专业医疗意见。',
    '您的健康问题很重要，请及时就医咨询专业医生。如果您还有其他问题，我很乐意继续为您解答。',
    '健康是最重要的，建议您定期体检，关注身体变化。如有具体症状，建议及时就医。',
    '请问您还有其他健康方面的问题想要了解吗？我可以为您提供更多健康知识。',
  ];

  final Map<String, List<String>> _knowledgeBase = {
    'hypertension': [
      '高血压患者日常注意事项：1.遵医嘱规律服药，不可擅自停药或减药；2.控制食盐摄入量，每天不超过5克；3.保持情绪稳定，避免激动；4.适当运动，如散步、太极拳；5.定期监测血压。',
      '高血压饮食建议：多吃蔬菜水果、全谷物、低脂奶制品；减少红肉、甜食和含糖饮料摄入；避免高盐食物如咸菜、加工肉类。',
      '血压控制目标：一般患者建议控制在140/90mmHg以下；合并糖尿病或肾病患者建议控制在130/80mmHg以下。',
    ],
    'diabetes': [
      '糖尿病管理要点：1.控制饮食，定时定量进餐；2.规律运动，每周至少150分钟中等强度运动；3.遵医嘱用药或注射胰岛素；4.定期监测血糖；5.注意足部护理。',
      '糖尿病饮食建议：控制总热量摄入；选择低升糖指数食物；多吃蔬菜；适量摄入优质蛋白；避免高糖食物和饮料。',
      '血糖监测频率：每天监测4-7次，包括空腹、三餐后2小时和睡前；根据血糖情况调整用药。',
    ],
    'osteoporosis': [
      '骨质疏松预防：1.摄入足够的钙和维生素D；2.规律进行负重运动如快走、太极；3.避免吸烟和过量饮酒；4.定期进行骨密度检查。',
      '骨质疏松饮食：多吃奶制品、豆制品、深绿色蔬菜；适量摄入鱼、虾、坚果；必要时补充钙剂和维生素D。',
      '骨质疏松患者注意：避免剧烈运动；防止跌倒；遵医嘱服用抗骨质疏松药物。',
    ],
    'cold': [
      '感冒护理：保证休息、清淡饮食、多喝水、保持室内通风。如出现高烧不退、呼吸困难等情况，请立即就医。',
      '感冒用药注意：避免滥用抗生素；按说明书服用感冒药；注意药物成分，避免重复用药。',
      '预防感冒：勤洗手；保持室内通风；接种流感疫苗；加强锻炼增强免疫力。',
    ],
    'fatigue': [
      '疲劳乏力可能的原因：睡眠不足、营养不均衡、缺乏运动、贫血、甲状腺功能减退、慢性疾病等。',
      '改善疲劳建议：保证充足睡眠，每天7-8小时；均衡饮食，多吃蔬菜水果和优质蛋白；适当进行散步等温和运动。',
      '何时就医：如果疲劳持续超过2周，或伴有体重明显下降、发热、呼吸困难等症状，应及时就医检查。',
    ],
    'gait': [
      '步态异常可能反映的健康问题：拖曳步态可能提示中风或帕金森病；宽基底步态可能与平衡障碍有关；剪刀步态可能提示神经系统疾病。',
      '改善步态建议：进行平衡训练如单脚站立；加强下肢力量锻炼；练习正确的走路姿势；必要时使用拐杖或助行器。',
      '步态不稳预防：保持步幅适中；行走时集中注意力；选择平整的路面；穿着防滑鞋。',
    ],
    'heart': [
      '心脏病患者注意事项：遵医嘱规律服药；控制血压、血脂、血糖；避免情绪激动和过度劳累；随身携带急救药物如硝酸甘油。',
      '心绞痛发作处理：立即停止活动，坐下休息；舌下含服硝酸甘油；保持冷静，必要时拨打急救电话。',
      '冠心病预防：戒烟限酒；控制体重；规律运动；保持良好心态；定期体检。',
    ],
    'anemia': [
      '贫血常见原因：缺铁、维生素B12缺乏、叶酸缺乏、慢性疾病等。老年人贫血可能表现为乏力、头晕、面色苍白。',
      '缺铁性贫血饮食：多吃富含铁的食物如红肉、动物肝脏、豆类、深绿色蔬菜；同时摄入富含维生素C的食物促进铁吸收。',
      '贫血患者注意：避免过度劳累；缓慢变换姿势防止头晕；遵医嘱补充铁剂；定期复查血常规。',
    ],
    'joint': [
      '关节炎管理：控制体重减轻关节负担；避免长时间保持同一姿势；适当进行温和的关节活动；遵医嘱使用抗炎药物；注意关节保暖。',
      '痛风预防：限制高嘌呤食物摄入如动物内脏、海鲜、啤酒；多喝水；控制体重；避免饮酒和高果糖饮料。',
      '关节疼痛处理：休息；冷敷或热敷；遵医嘱用药；如果疼痛持续或加重，及时就医。',
    ],
    'sleep': [
      '改善睡眠建议：保持规律的作息时间；建立放松的睡前习惯；保持卧室安静、黑暗、凉爽；避免睡前使用电子设备；适量运动。',
      '失眠原因：压力过大、焦虑、抑郁、环境因素、生理因素等。如果失眠持续超过1个月，建议寻求专业帮助。',
      '睡前禁忌：避免喝咖啡、浓茶和酒精；避免剧烈运动；避免吃得过饱；避免在床上工作或看电视。',
    ],
    'diet': [
      '老年人饮食原则：均衡营养；易于消化；少量多餐；低盐低脂；充足饮水。',
      '健康饮食习惯：多吃蔬菜水果；适量摄入优质蛋白；选择全谷物；减少油炸和加工食品；控制总热量摄入。',
      '饮食注意事项：细嚼慢咽；避免过烫食物；注意饮食卫生；根据健康状况调整饮食。',
    ],
    'exercise': [
      '老年人运动建议：选择适合的运动如散步、太极、哑铃操；循序渐进；持之以恒；运动前后做好热身和放松。',
      '运动注意事项：避免剧烈运动；运动时量力而行；注意运动安全；如有不适立即停止休息。',
      '运动频率：每周至少150分钟中等强度运动；每天30分钟，每周5天；可分次进行。',
    ],
    'memory': [
      '改善记忆力建议：保持大脑活跃，如阅读、下棋；保持社交活动；规律运动；健康饮食；保证充足睡眠。',
      '记忆力下降原因：年龄增长、睡眠不足、压力过大、抑郁、某些疾病如阿尔茨海默病等。',
      '何时就医：如果记忆力下降明显影响日常生活，或出现其他认知问题，应及时就医检查。',
    ],
    'emotion': [
      '调节情绪建议：保持积极心态；多与家人朋友沟通；培养兴趣爱好；适当运动；保证充足睡眠。',
      '抑郁症状：持续低落的情绪、失去兴趣、食欲改变、睡眠障碍、疲劳乏力、注意力不集中等。',
      '寻求帮助：如果情绪问题持续超过2周，影响日常生活，建议寻求家人支持或专业心理帮助。',
    ],
    'constipation': [
      '改善便秘建议：多喝水；多吃富含膳食纤维的食物；规律运动；养成定时排便习惯；避免滥用泻药。',
      '便秘原因：饮食中膳食纤维不足、饮水少、活动减少、药物副作用等。',
      '何时就医：便秘持续超过2周；大便带血或黏液；腹痛明显；体重短期内明显下降。',
    ],
    'climbing': [
      '爬楼梯注意事项：如果有膝关节疾病、高血压或心脏病，建议减少爬楼梯次数；每次不超过3-4层，中间适当休息；下楼时更缓慢。',
      '爬楼梯风险：对膝关节压力较大；可能导致血压突然升高；增加摔倒风险。建议根据自身情况适度爬楼。',
      '替代方案：选择电梯；使用拐杖辅助；寻求家人帮助；进行适当的腿部力量训练。',
    ],
    'stroke': [
      '中风危险因素：高血压、糖尿病、高血脂、房颤、吸烟、肥胖、缺乏运动等。控制这些因素能有效降低中风风险。',
      '中风早期症状：FAST原则——面部不对称、手臂无力、言语不清、时间就是生命。',
      '中风康复：在医生指导下进行康复训练；保持积极心态；家人给予鼓励和支持。',
    ],
    'cancer': [
      '癌症预防要点：戒烟限酒；保持健康体重；规律运动；多吃蔬菜水果和全谷物；减少红肉和加工肉类摄入；定期进行癌症筛查。',
      '癌症筛查建议：肺癌（低剂量CT）、乳腺癌（乳腺X线检查）、结直肠癌（肠镜）等，建议根据年龄和风险定期筛查。',
      '癌症患者注意：保持乐观心态；积极配合治疗；注意营养支持；适当进行身体活动；定期复查。',
    ],
    'respiratory': [
      '哮喘管理：遵医嘱使用吸入药物；避免接触过敏原；保持室内通风；随身携带急救吸入器。',
      '慢阻肺管理：戒烟是关键；坚持规律用药；进行呼吸康复训练；预防感冒和呼吸道感染。',
      '咳嗽处理：多喝水；保持室内湿度；避免刺激性气体；如果咳嗽持续超过2周或伴有其他症状，应就医检查。',
    ],
    'kidney': [
      '肾病管理：控制血压和血糖；低盐饮食；适量优质蛋白摄入；避免使用肾毒性药物；定期检查肾功能。',
      '水肿处理：限制液体摄入；抬高下肢；遵医嘱使用利尿剂；及时就医明确水肿原因。',
      '透析患者注意：严格遵守透析治疗计划；控制体重增长；限制液体摄入；注意饮食中钾、磷的控制。',
    ],
    'liver': [
      '肝脏保护：限制饮酒或不饮酒；均衡饮食；避免滥用药物和保健品；接种乙肝疫苗；定期检查肝功能。',
      '脂肪肝管理：控制体重；规律运动；调整饮食结构；戒酒；控制血糖和血脂。',
      '肝炎注意：遵医嘱治疗；定期复查；注意休息；饮食清淡；避免油腻食物。',
    ],
  };

  final Map<String, List<String>> _categoryKeywords = {
    'hypertension': ['高血压', '血压高', '血压'],
    'diabetes': ['糖尿病', '血糖', '糖尿'],
    'osteoporosis': ['骨质疏松', '骨头', '骨密度'],
    'cold': ['感冒', '发烧', '咳嗽', '流涕'],
    'fatigue': ['累', '疲劳', '乏力', '没力气'],
    'gait': ['走路', '步态', '步伐', '行走'],
    'heart': ['心脏', '心脏病', '冠心病', '心绞痛'],
    'anemia': ['贫血', '缺铁', '头晕'],
    'joint': ['关节', '关节炎', '痛风', '膝盖'],
    'sleep': ['睡眠', '失眠', '睡觉'],
    'diet': ['饮食', '吃', '食物'],
    'exercise': ['运动', '锻炼', '健身'],
    'memory': ['记忆', '忘记', '记性'],
    'emotion': ['心情', '情绪', '抑郁'],
    'constipation': ['便秘', '大便'],
    'climbing': ['爬楼', '楼梯'],
    'stroke': ['中风', '脑梗', '脑出血'],
    'cancer': ['癌症', '肿瘤'],
    'respiratory': ['哮喘', '呼吸', '慢阻肺'],
    'kidney': ['肾脏', '肾病', '水肿'],
    'liver': ['肝脏', '肝炎', '脂肪肝'],
  };

  final List<String> _followUpQuestions = [
    '您还有什么想了解的吗？我很乐意为您解答。',
    '需要我为您提供更详细的信息吗？',
    '如果还有其他问题，随时可以问我哦！',
    '您还关心哪些方面的健康问题呢？',
    '需要我进一步解释什么吗？',
    '还有什么我可以帮助您的吗？',
    '您是否还有其他健康问题想要咨询？',
    '如果您还有疑问，欢迎继续提问。',
  ];

  final Map<String, List<String>> _categoryFollowUps = {
    'heart': [
      '您是否有胸闷、心慌或胸痛等症状？',
      '需要我介绍心脏病发作时的急救措施吗？',
      '您了解如何正确服用心脏药物吗？',
    ],
    'stroke': [
      '您或家人是否出现过面部麻木、言语不清等情况？',
      '需要我教您如何识别中风的早期症状吗？',
      '您了解中风后的康复训练方法吗？',
    ],
    'hypertension': [
      '您平时测量血压的频率是多少？',
      '需要我介绍高血压患者的饮食注意事项吗？',
      '您了解血压控制的目标值吗？',
    ],
    'diabetes': [
      '您平时血糖控制得怎么样？',
      '需要我介绍糖尿病足的护理方法吗？',
      '您了解如何正确注射胰岛素吗？',
    ],
    'gait': [
      '您平时走路是否感觉不稳或容易绊倒？',
      '需要我介绍改善平衡能力的训练方法吗？',
      '您是否使用拐杖或助行器辅助行走？',
    ],
    'exercise': [
      '您平时喜欢进行哪些运动？',
      '需要我推荐适合老年人的运动方式吗？',
      '您了解运动前后的注意事项吗？',
    ],
    'diet': [
      '您平时的饮食习惯怎么样？',
      '需要我为您推荐适合老年人的食谱吗？',
      '您了解如何合理搭配饮食吗？',
    ],
    'sleep': [
      '您平时的睡眠质量怎么样？',
      '需要我介绍改善睡眠的方法吗？',
      '您了解睡前不宜做哪些事情吗？',
    ],
    'cold': [
      '您是否还有发烧、流涕等其他症状？',
      '需要我介绍感冒期间的饮食建议吗？',
      '您了解何时需要就医治疗感冒吗？',
    ],
    'respiratory': [
      '您是否有气喘、胸闷或呼吸困难等症状？',
      '需要我介绍哮喘发作时的应对方法吗？',
      '您了解如何正确使用吸入器吗？',
    ],
    'joint': [
      '您哪个关节疼痛比较明显？',
      '需要我介绍关节保暖的方法吗？',
      '您了解如何进行关节康复训练吗？',
    ],
    'memory': [
      '您是否感觉最近记忆力下降明显？',
      '需要我介绍改善记忆力的方法吗？',
      '您平时喜欢进行哪些脑力活动？',
    ],
    'emotion': [
      '您最近的心情怎么样？',
      '需要我介绍调节情绪的方法吗？',
      '您平时有什么兴趣爱好吗？',
    ],
    'constipation': [
      '您便秘的情况持续多久了？',
      '需要我介绍改善便秘的饮食方法吗？',
      '您了解长期便秘的危害吗？',
    ],
    'climbing': [
      '您平时爬楼梯会感到气喘或膝盖疼痛吗？',
      '需要我介绍保护膝关节的方法吗？',
      '您是否考虑使用电梯代替爬楼梯？',
    ],
  };

  String _getSmartResponse(String message) {
    message = message.toLowerCase().trim();

    if (_isGreeting(message)) {
      return _greetings[Random().nextInt(_greetings.length)];
    }

    if (_isThanks(message)) {
      return _thanksResponses[Random().nextInt(_thanksResponses.length)];
    }

    final matchedCategory = _matchCategory(message);
    if (matchedCategory != null &&
        _knowledgeBase.containsKey(matchedCategory)) {
      final responses = _knowledgeBase[matchedCategory]!;
      final baseResponse = responses[Random().nextInt(responses.length)];
      return _addFollowUp(baseResponse, matchedCategory);
    }

    if (_conversationHistory.length > 2) {
      return _generateContextResponse(message);
    }

    return _generalResponses[Random().nextInt(_generalResponses.length)];
  }

  bool _isGreeting(String message) {
    final greetings = ['你好', '您好', '嗨', '早上好', '下午好', '晚上好'];
    return greetings.any((greeting) => message.contains(greeting));
  }

  bool _isThanks(String message) {
    final thanks = ['谢谢', '感谢', '辛苦了', '谢谢了'];
    return thanks.any((thank) => message.contains(thank));
  }

  String? _matchCategory(String message) {
    for (final entry in _categoryKeywords.entries) {
      final category = entry.key;
      final keywords = entry.value;
      if (keywords.any((keyword) => message.contains(keyword))) {
        return category;
      }
    }
    return null;
  }

  String _addFollowUp(String response, String category) {
    String followUp;

    if (_categoryFollowUps.containsKey(category)) {
      final categoryFollows = _categoryFollowUps[category]!;
      followUp = categoryFollows[Random().nextInt(categoryFollows.length)];
    } else {
      followUp =
          _followUpQuestions[Random().nextInt(_followUpQuestions.length)];
    }

    return '$response\n\n$followUp';
  }

  String _generateContextResponse(String message) {
    final contextResponses = [
      '根据我们之前的对话，我可以为您提供更多相关信息。${_followUpQuestions[Random().nextInt(_followUpQuestions.length)]}',
      '结合您之前提到的情况，${_generalResponses[Random().nextInt(_generalResponses.length)]}',
      '关于您关心的问题，${_generalResponses[Random().nextInt(_generalResponses.length)]}',
    ];
    return contextResponses[Random().nextInt(contextResponses.length)];
  }

  Future<void> clearHistory() async {
    _conversationHistory.clear();
    _currentConversationId = null;
    await DatabaseService.instance.clearChatHistory();
  }

  List<ChatMessage> get history => _conversationHistory;
}
