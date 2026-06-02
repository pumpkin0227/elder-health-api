import requests
import json
import random
from typing import List, Dict, Optional, Any

class DeepSeekClient:
    def __init__(self, api_key: str):
        self.api_key = api_key
        self.base_url = "https://api.deepseek.com/v1"
        self.headers = {
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json"
        }
        self.knowledge_base = self._build_knowledge_base()
        self.intent_patterns = self._build_intent_patterns()
        self.emergency_keywords = self._build_emergency_keywords()
        self.follow_up_questions = {
            "health_advice": [
                "您还有什么想了解的吗？",
                "需要我提供更详细的信息吗？",
                "您还关心哪些方面的健康问题呢？",
            ],
            "symptom_check": [
                "您还有其他不适症状吗？",
                "这种情况持续多久了？",
                "有伴随其他症状吗？",
            ],
            "diet_advice": [
                "需要我推荐具体的食谱吗？",
                "您平时饮食习惯怎么样？",
                "还有什么饮食方面的问题吗？",
            ],
            "exercise_advice": [
                "您平时喜欢进行哪些运动？",
                "需要我推荐适合您的运动方式吗？",
                "运动时需要注意什么吗？",
            ],
            "medication": [
                "您正在服用哪些药物？",
                "需要了解药物的注意事项吗？",
                "服药时间有什么疑问吗？",
            ],
        }

    def _build_knowledge_base(self) -> Dict[str, List[str]]:
        return {
            "hypertension": [
                "高血压患者日常注意事项：1.遵医嘱规律服药，不可擅自停药或减药；2.控制食盐摄入量，每天不超过5克；3.保持情绪稳定，避免激动；4.适当运动，如散步、太极拳；5.定期监测血压。",
                "高血压饮食建议：多吃蔬菜水果、全谷物、低脂奶制品；减少红肉、甜食和含糖饮料摄入；避免高盐食物如咸菜、加工肉类。",
                "血压控制目标：一般患者建议控制在140/90mmHg以下；合并糖尿病或肾病患者建议控制在130/80mmHg以下。",
            ],
            "diabetes": [
                "糖尿病管理要点：1.控制饮食，定时定量进餐；2.规律运动，每周至少150分钟中等强度运动；3.遵医嘱用药或注射胰岛素；4.定期监测血糖；5.注意足部护理。",
                "糖尿病饮食建议：控制总热量摄入；选择低升糖指数食物；多吃蔬菜；适量摄入优质蛋白；避免高糖食物和饮料。",
                "血糖监测频率：每天监测4-7次，包括空腹、三餐后2小时和睡前；根据血糖情况调整用药。",
            ],
            "osteoporosis": [
                "骨质疏松预防：1.摄入足够的钙和维生素D；2.规律进行负重运动如快走、太极；3.避免吸烟和过量饮酒；4.定期进行骨密度检查。",
                "骨质疏松饮食：多吃奶制品、豆制品、深绿色蔬菜；适量摄入鱼、虾、坚果；必要时补充钙剂和维生素D。",
                "骨质疏松患者注意：避免剧烈运动；防止跌倒；遵医嘱服用抗骨质疏松药物。",
            ],
            "cold": [
                "感冒护理：保证休息、清淡饮食、多喝水、保持室内通风。如出现高烧不退、呼吸困难等情况，请立即就医。",
                "感冒用药注意：避免滥用抗生素；按说明书服用感冒药；注意药物成分，避免重复用药。",
                "预防感冒：勤洗手；保持室内通风；接种流感疫苗；加强锻炼增强免疫力。",
            ],
            "fatigue": [
                "疲劳乏力可能的原因：睡眠不足、营养不均衡、缺乏运动、贫血、甲状腺功能减退、慢性疾病等。",
                "改善疲劳建议：保证充足睡眠，每天7-8小时；均衡饮食，多吃蔬菜水果和优质蛋白；适当进行散步等温和运动。",
                "何时就医：如果疲劳持续超过2周，或伴有体重明显下降、发热、呼吸困难等症状，应及时就医检查。",
            ],
            "gait": [
                "步态异常可能反映的健康问题：拖曳步态可能提示中风或帕金森病；宽基底步态可能与平衡障碍有关；剪刀步态可能提示神经系统疾病。",
                "改善步态建议：进行平衡训练如单脚站立；加强下肢力量锻炼；练习正确的走路姿势；必要时使用拐杖或助行器。",
                "步态不稳预防：保持步幅适中；行走时集中注意力；选择平整的路面；穿着防滑鞋。",
            ],
            "heart": [
                "心脏病患者注意事项：遵医嘱规律服药；控制血压、血脂、血糖；避免情绪激动和过度劳累；随身携带急救药物如硝酸甘油。",
                "心绞痛发作处理：立即停止活动，坐下休息；舌下含服硝酸甘油；保持冷静，必要时拨打急救电话。",
                "冠心病预防：戒烟限酒；控制体重；规律运动；保持良好心态；定期体检。",
            ],
            "anemia": [
                "贫血常见原因：缺铁、维生素B12缺乏、叶酸缺乏、慢性疾病等。老年人贫血可能表现为乏力、头晕、面色苍白。",
                "缺铁性贫血饮食：多吃富含铁的食物如红肉、动物肝脏、豆类、深绿色蔬菜；同时摄入富含维生素C的食物促进铁吸收。",
                "贫血患者注意：避免过度劳累；缓慢变换姿势防止头晕；遵医嘱补充铁剂；定期复查血常规。",
            ],
            "joint": [
                "关节炎管理：控制体重减轻关节负担；避免长时间保持同一姿势；适当进行温和的关节活动；遵医嘱使用抗炎药物；注意关节保暖。",
                "痛风预防：限制高嘌呤食物摄入如动物内脏、海鲜、啤酒；多喝水；控制体重；避免饮酒和高果糖饮料。",
                "关节疼痛处理：休息；冷敷或热敷；遵医嘱用药；如果疼痛持续或加重，及时就医。",
            ],
            "back_pain": [
                "腰疼常见原因：肌肉劳损、腰椎间盘突出、骨质疏松、泌尿系统疾病、妇科疾病等。老年人腰疼需警惕骨质疏松性骨折。",
                "腰疼缓解方法：适当休息但避免长期卧床；热敷或按摩可以缓解肌肉紧张；注意腰部保暖；避免弯腰提重物；必要时服用止痛药。",
                "腰疼何时就医：疼痛持续超过2周不缓解；伴有腿部麻木或无力；出现大小便失禁；夜间疼痛明显加重。",
                "预防腰疼建议：保持正确坐姿；睡硬板床；适当进行腰背肌肉锻炼；控制体重；避免久坐久站。",
            ],
            "headache": [
                "头痛常见原因：血压升高、睡眠不足、情绪紧张、颈椎病、视力问题等。老年人头痛需特别注意测量血压。",
                "头痛缓解方法：保证充足睡眠；放松心情；适当按摩太阳穴；避免强光和噪音刺激；测量血压排除高血压。",
                "头痛何时就医：突然剧烈头痛；伴有恶心呕吐、视物模糊；头痛反复发作且加重；服用止痛药无法缓解。",
                "预防头痛建议：规律作息；保持情绪稳定；避免长时间使用电子产品；适当进行户外活动；定期检查血压。",
            ],
            "dizziness": [
                "头晕常见原因：颈椎病、脑供血不足、低血糖、贫血、耳石症等。老年人头晕需警惕跌倒风险。",
                "头晕缓解方法：立即坐下或躺下休息；测量血压；补充水分和糖分；避免突然改变体位；必要时寻求他人帮助。",
                "头晕何时就医：反复发作的头晕；伴有视物模糊、语言不清、肢体无力；头晕伴有剧烈头痛；站立时头晕明显加重。",
                "预防头晕建议：起身时动作缓慢；保持充足睡眠；补充足够的水分和营养；进行平衡训练；定期体检排除潜在疾病。",
            ],
            "digestion": [
                "老年人消化问题：随着年龄增长，胃肠蠕动减慢，消化液分泌减少，容易出现腹胀、便秘、消化不良等问题。",
                "改善消化建议：细嚼慢咽，每口饭咀嚼20-30次；少食多餐，避免过饱；多吃富含膳食纤维的食物；饭后适当散步。",
                "消化问题何时就医：持续腹胀腹痛；出现呕血或黑便；吞咽困难；体重明显下降；大便性状改变超过2周。",
                "健胃消食食物：山楂、陈皮、麦芽等有助于消化；酸奶含有益生菌有助于肠道健康；小米粥等清淡食物易消化吸收。",
            ],
            "sleep": [
                "改善睡眠建议：保持规律的作息时间；建立放松的睡前习惯；保持卧室安静、黑暗、凉爽；避免睡前使用电子设备；适量运动。",
                "失眠原因：压力过大、焦虑、抑郁、环境因素、生理因素等。如果失眠持续超过1个月，建议寻求专业帮助。",
                "睡前禁忌：避免喝咖啡、浓茶和酒精；避免剧烈运动；避免吃得过饱；避免在床上工作或看电视。",
            ],
            "diet": [
                "老年人饮食原则：均衡营养；易于消化；少量多餐；低盐低脂；充足饮水。",
                "健康饮食习惯：多吃蔬菜水果；适量摄入优质蛋白；选择全谷物；减少油炸和加工食品；控制总热量摄入。",
                "饮食注意事项：细嚼慢咽；避免过烫食物；注意饮食卫生；根据健康状况调整饮食。",
            ],
            "exercise": [
                "老年人运动建议：选择适合的运动如散步、太极、哑铃操；循序渐进；持之以恒；运动前后做好热身和放松。",
                "运动注意事项：避免剧烈运动；运动时量力而行；注意运动安全；如有不适立即停止休息。",
                "运动频率：每周至少150分钟中等强度运动；每天30分钟，每周5天；可分次进行。",
            ],
            "memory": [
                "改善记忆力建议：保持大脑活跃，如阅读、下棋；保持社交活动；规律运动；健康饮食；保证充足睡眠。",
                "记忆力下降原因：年龄增长、睡眠不足、压力过大、抑郁、某些疾病如阿尔茨海默病等。",
                "何时就医：如果记忆力下降明显影响日常生活，或出现其他认知问题，应及时就医检查。",
            ],
            "emotion": [
                "调节情绪建议：保持积极心态；多与家人朋友沟通；培养兴趣爱好；适当运动；保证充足睡眠。",
                "抑郁症状：持续低落的情绪、失去兴趣、食欲改变、睡眠障碍、疲劳乏力、注意力不集中等。",
                "寻求帮助：如果情绪问题持续超过2周，影响日常生活，建议寻求家人支持或专业心理帮助。",
            ],
            "constipation": [
                "改善便秘建议：多喝水；多吃富含膳食纤维的食物；规律运动；养成定时排便习惯；避免滥用泻药。",
                "便秘原因：饮食中膳食纤维不足、饮水少、活动减少、药物副作用等。",
                "何时就医：便秘持续超过2周；大便带血或黏液；腹痛明显；体重短期内明显下降。",
            ],
            "climbing": [
                "爬楼梯注意事项：如果有膝关节疾病、高血压或心脏病，建议减少爬楼梯次数；每次不超过3-4层，中间适当休息；下楼时更要缓慢。",
                "爬楼梯风险：对膝关节压力较大；可能导致血压突然升高；增加摔倒风险。建议根据自身情况适度爬楼。",
                "替代方案：选择电梯；使用拐杖辅助；寻求家人帮助；进行适当的腿部力量训练。",
            ],
            "water": [
                "老年人每天饮水量建议：一般建议每天喝1500-2000毫升水。可以分多次小口饮用，不要等到口渴才喝。",
                "正确的饮水方法：早晨起床后空腹喝一杯温水；餐前半小时喝一杯水；运动后及时补充水分；睡前1-2小时适量饮水。",
                "饮水注意事项：避免一次性大量饮水；水温不宜过高或过低；不要用饮料代替白开水；肾功能不全者应遵医嘱控制饮水量。",
            ],
            "stroke": [
                "中风危险因素：高血压、糖尿病、高血脂、房颤、吸烟、肥胖、缺乏运动等。控制这些因素能有效降低中风风险。",
                "中风早期症状：FAST原则——面部不对称、手臂无力、言语不清、时间就是生命。",
                "中风康复：在医生指导下进行康复训练；保持积极心态；家人给予鼓励和支持。",
            ],
            "cancer": [
                "癌症预防要点：戒烟限酒；保持健康体重；规律运动；多吃蔬菜水果和全谷物；减少红肉和加工肉类摄入；定期进行癌症筛查。",
                "癌症筛查建议：肺癌（低剂量CT）、乳腺癌（乳腺X线检查）、结直肠癌（肠镜）等，建议根据年龄和风险定期筛查。",
                "癌症患者注意：保持乐观心态；积极配合治疗；注意营养支持；适当进行身体活动；定期复查。",
            ],
            "respiratory": [
                "哮喘管理：遵医嘱使用吸入药物；避免接触过敏原；保持室内通风；随身携带急救吸入器。",
                "慢阻肺管理：戒烟是关键；坚持规律用药；进行呼吸康复训练；预防感冒和呼吸道感染。",
                "咳嗽处理：多喝水；保持室内湿度；避免刺激性气体；如果咳嗽持续超过2周或伴有其他症状，应就医检查。",
            ],
            "kidney": [
                "肾病管理：控制血压和血糖；低盐饮食；适量优质蛋白摄入；避免使用肾毒性药物；定期检查肾功能。",
                "水肿处理：限制液体摄入；抬高下肢；遵医嘱使用利尿剂；及时就医明确水肿原因。",
                "透析患者注意：严格遵守透析治疗计划；控制体重增长；限制液体摄入；注意饮食中钾、磷的控制。",
            ],
            "liver": [
                "肝脏保护：限制饮酒或不饮酒；均衡饮食；避免滥用药物和保健品；接种乙肝疫苗；定期检查肝功能。",
                "脂肪肝管理：控制体重；规律运动；调整饮食结构；戒酒；控制血糖和血脂。",
                "肝炎注意：遵医嘱治疗；定期复查；注意休息；饮食清淡；避免油腻食物。",
            ],
        }

    def _build_intent_patterns(self) -> Dict[str, List[str]]:
        return {
            "health_advice": ["健康", "保健", "养生", "注意事项", "建议"],
            "symptom_check": ["症状", "不舒服", "难受", "感觉", "出现", "表现"],
            "diet_advice": ["吃", "饮食", "食物", "忌口", "宜吃", "忌吃", "能吃", "不能吃"],
            "exercise_advice": ["运动", "锻炼", "健身", "活动", "散步", "太极"],
            "medication": ["药", "服药", "药物", "用药", "剂量"],
            "disease_info": ["病", "疾病", "症", "综合征", "感染"],
            "emergency": ["紧急", "救命", "胸痛", "呼吸困难", "晕倒", "昏迷"],
            "greeting": ["你好", "您好", "嗨", "早上好", "下午好"],
            "thanks": ["谢谢", "感谢", "辛苦了"],
            "general": ["什么", "怎么", "为什么", "如何", "可以", "应该"],
        }

    def _build_emergency_keywords(self) -> Dict[str, int]:
        return {
            "胸痛": 3,
            "呼吸困难": 3,
            "失去意识": 3,
            "晕倒": 3,
            "昏迷": 3,
            "心跳加速": 2,
            "持续高烧": 2,
            "咳血": 2,
            "吐血": 2,
            "便血": 2,
            "剧烈头痛": 2,
            "视力模糊": 2,
            "肢体麻木": 2,
            "无法说话": 2,
            "严重腹痛": 2,
        }

    def _detect_intent(self, message: str) -> str:
        message_lower = message.lower()
        
        for intent, patterns in self.intent_patterns.items():
            for pattern in patterns:
                if pattern in message_lower:
                    return intent
        
        return "general"

    def _extract_entities(self, message: str, user_profile: Optional[Dict] = None) -> Dict[str, Any]:
        entities = {}
        
        if user_profile:
            entities["user_profile"] = user_profile
        
        disease_keywords = ["高血压", "糖尿病", "骨质疏松", "心脏病", "中风", "贫血", "关节炎", "痛风"]
        for disease in disease_keywords:
            if disease in message:
                entities["disease"] = disease
                break
        
        food_keywords = ["西瓜", "苹果", "香蕉", "牛奶", "鸡蛋", "肉", "菜", "饭"]
        for food in food_keywords:
            if food in message:
                entities["food"] = food
                break
        
        age_patterns = ["岁", "年龄", "多大"]
        for pattern in age_patterns:
            if pattern in message:
                entities["age_related"] = True
                break
        
        return entities

    def _detect_emergency(self, message: str) -> Optional[str]:
        message_lower = message.lower()
        max_level = 0
        
        for keyword, level in self.emergency_keywords.items():
            if keyword in message_lower:
                max_level = max(max_level, level)
        
        if max_level == 3:
            return "high"
        elif max_level == 2:
            return "medium"
        return None

    def _match_knowledge(self, message: str) -> Optional[str]:
        message_lower = message.lower()
        
        for category, responses in self.knowledge_base.items():
            keywords = self._get_category_keywords(category)
            for keyword in keywords:
                if keyword in message_lower:
                    return responses[random.randint(0, len(responses) - 1)]
        
        return None

    def _get_category_keywords(self, category: str) -> List[str]:
        keyword_map = {
            "hypertension": ["高血压", "血压高", "血压"],
            "diabetes": ["糖尿病", "血糖", "糖尿"],
            "osteoporosis": ["骨质疏松", "骨头", "骨密度"],
            "cold": ["感冒", "发烧", "咳嗽", "流涕"],
            "fatigue": ["累", "疲劳", "乏力", "没力气"],
            "gait": ["走路", "步态", "步伐", "行走"],
            "heart": ["心脏", "心脏病", "冠心病", "心绞痛"],
            "anemia": ["贫血", "缺铁", "头晕"],
            "joint": ["关节", "关节炎", "痛风", "膝盖"],
            "back_pain": ["腰疼", "腰痛", "腰酸", "腰部", "后背疼", "后腰"],
            "headache": ["头疼", "头痛", "脑袋疼", "头昏"],
            "dizziness": ["头晕", "眩晕", "头昏", "晕", "眼花"],
            "digestion": ["消化", "腹胀", "肚子胀", "肠胃", "胃不舒服", "消化不良"],
            "sleep": ["睡眠", "失眠", "睡觉", "睡不着", "睡眠不好"],
            "diet": ["饮食", "吃", "食物"],
            "exercise": ["运动", "锻炼", "健身"],
            "memory": ["记忆", "忘记", "记性"],
            "emotion": ["心情", "情绪", "抑郁"],
            "constipation": ["便秘", "大便"],
            "climbing": ["爬楼", "楼梯"],
            "water": ["喝水", "饮水", "喝水量", "饮水量", "喝多少水"],
            "stroke": ["中风", "脑梗", "脑出血"],
            "cancer": ["癌症", "肿瘤"],
            "respiratory": ["哮喘", "呼吸", "慢阻肺"],
            "kidney": ["肾脏", "肾病", "水肿"],
            "liver": ["肝脏", "肝炎", "脂肪肝"],
        }
        return keyword_map.get(category, [category])

    def _generate_follow_up(self, intent: str) -> str:
        questions = self.follow_up_questions.get(intent, self.follow_up_questions["health_advice"])
        return questions[random.randint(0, len(questions) - 1)]

    def _build_prompt(self, message: str, history: List[Dict], user_profile: Optional[Dict] = None) -> str:
        prompt = "你是一位专业的健康助手，擅长为老年人提供健康咨询服务。\n\n"
        
        if user_profile:
            profile_info = "\n用户信息：\n"
            if user_profile.get("age"):
                profile_info += f"- 年龄：{user_profile['age']}岁\n"
            if user_profile.get("gender"):
                profile_info += f"- 性别：{user_profile['gender']}\n"
            if user_profile.get("diseases"):
                profile_info += f"- 已知疾病：{', '.join(user_profile['diseases'])}\n"
            if user_profile.get("medications"):
                profile_info += f"- 正在服用的药物：{', '.join(user_profile['medications'])}\n"
            prompt += profile_info
        
        prompt += "\n对话历史：\n"
        for msg in history[-5:]:
            role = "用户" if msg["role"] == "user" else "助手"
            prompt += f"{role}：{msg['content']}\n"
        
        prompt += f"\n用户当前问题：{message}\n\n"
        prompt += "请根据用户的健康档案和对话历史，给出专业、友好、易懂的健康建议。回答要简洁明了，适合老年人理解。"
        
        return prompt

    def chat_with_context(self, message: str, history: List[Dict], user_profile: Optional[Dict] = None) -> Dict[str, Any]:
        intent = self._detect_intent(message)
        entities = self._extract_entities(message, user_profile)
        warning_level = self._detect_emergency(message)
        
        if warning_level == "high":
            answer = "⚠️ 紧急警告：您描述的症状可能非常危险，请立即拨打急救电话120或联系家人！请保持冷静，等待救援。"
            sources = ["紧急医疗指南"]
        elif warning_level == "medium":
            answer = "⚠️ 注意：您描述的症状需要关注。建议尽快联系医生进行检查。"
            sources = ["健康风险评估指南"]
        else:
            knowledge_response = self._match_knowledge(message)
            
            if knowledge_response:
                answer = knowledge_response
                sources = ["老年健康知识库"]
            else:
                answer = self._get_general_response(message)
                sources = ["健康助手通用建议"]
        
        follow_up = self._generate_follow_up(intent)
        answer += f"\n\n{follow_up}"
        
        return {
            "answer": answer,
            "intent": intent,
            "entities": entities,
            "confidence": 0.9,
            "sources": sources,
            "warning_level": warning_level,
            "next_question": follow_up,
        }

    def _call_deepseek_api(self, message: str, history: List[Dict], user_profile: Optional[Dict] = None) -> str:
        prompt = self._build_prompt(message, history, user_profile)
        
        try:
            response = requests.post(
                f"{self.base_url}/chat/completions",
                headers=self.headers,
                json={
                    "model": "deepseek-chat",
                    "messages": [
                        {"role": "system", "content": "你是一位专业的健康助手，擅长为老年人提供健康咨询服务。回答要简洁、友好、易懂。"},
                        {"role": "user", "content": prompt}
                    ],
                    "max_tokens": 500,
                    "temperature": 0.7
                },
                timeout=30
            )
            
            if response.status_code == 200:
                result = response.json()
                return result["choices"][0]["message"]["content"].strip()
            else:
                return self._get_fallback_response(message)
        
        except Exception as e:
            print(f"API call failed: {e}")
            return self._get_fallback_response(message)

    def _get_fallback_response(self, message: str) -> str:
        responses = [
            "您的问题我已经记录下来了。关于健康问题，建议您咨询专业医生以获得准确的诊断。",
            "感谢您的提问！由于当前网络状况或服务限制，我暂时无法提供详细回答。请稍后再试或咨询您的主治医生。",
            "您关心的健康问题很重要，建议您及时就医，由专业医生为您提供专业的诊断和建议。",
        ]
        return responses[random.randint(0, len(responses) - 1)]
    
    def _get_general_response(self, message: str) -> str:
        responses = [
            "关于您的这个问题，我建议您咨询专业医生以获得准确的诊断和建议。不同的身体状况需要个性化的医疗指导。",
            "您的健康问题很重要。由于这是一个比较专业的问题，建议您联系您的主治医生或家庭医生获取更详细的指导。",
            "感谢您的提问！针对您的具体情况，建议您预约医生进行面对面咨询，这样可以获得更准确的健康指导。",
            "您的提问涉及的专业健康知识，建议您咨询医疗专业人士。医生可以根据您的整体健康状况提供最合适的建议。",
        ]
        return responses[random.randint(0, len(responses) - 1)]