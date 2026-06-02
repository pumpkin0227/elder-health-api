"""
苏格拉底问诊官 - 核心追问服务
负责根据症状生成追问问题，并提供权威健康信息
"""
from typing import Dict, List, Any, Optional
import os
from dotenv import load_dotenv
import json

from ..models import QAPair, UserContext
from ..dao import RiskRuleDAO
from .medlineplus_service import medlineplus_service


load_dotenv()


class SocraticInterviewer:
    """苏格拉底问诊官 - 管理追问流程"""
    
    def __init__(self):
        # 症状类型对应的追问模板
        self.symptom_templates = self._load_symptom_templates()
        # 症状关键词映射
        self.symptom_keywords = self._load_symptom_keywords()
    
    def _load_symptom_templates(self) -> Dict[str, List[str]]:
        """加载症状追问模板"""
        return {
            "headache": [
                "是持续性的还是一阵一阵的？",
                "疼痛位置在哪里？太阳穴、后脑勺还是整个头？",
                "有没有伴随恶心、想吐？",
                "最近有没有摔倒或者撞到头？",
                "头痛的时候有没有影响视力？"
            ],
            "dizziness": [
                "是感觉天旋地转，还是头重脚轻？",
                "转头或者翻身的时候会加重吗？",
                "有没有伴随耳鸣或者听不清？",
                "最近有没有测量过血压？",
                "有没有摔倒过或者差点摔倒？"
            ],
            "foot_numbness": [
                "是左脚还是右脚？还是两只脚都麻？",
                "具体是脚底、脚背还是整个脚？",
                "感觉像针扎、蚂蚁爬，还是踩棉花？",
                "走路的时候会加重吗？",
                "有糖尿病吗？血糖控制得怎么样？"
            ],
            "chest_pain": [
                "疼痛在胸部哪个位置？",
                "是像石头压着、针扎还是其他感觉？",
                "活动的时候会加重吗？",
                "有没有出汗或者呼吸困难？",
                "以前有心脏病吗？"
            ],
            "joint_pain": [
                "哪个关节疼？膝盖、手关节还是肩膀？",
                "关节肿不肿？红不红？",
                "早晨起来会不会僵硬？",
                "最近有没有受伤或者受凉？",
                "之前有查过尿酸吗？"
            ],
            "back_pain": [
                "疼痛在腰的哪个位置？上腰还是下腰？",
                "会不会传到腿上？",
                "咳嗽或者用力的时候会不会加重？",
                "最近有没有搬重物或者扭到腰？",
                "走路或者久站会不会疼？"
            ],
            "stomachache": [
                "肚子痛在哪个位置？上腹部还是下腹部？",
                "是痛、胀痛还是绞痛？",
                "有没有恶心、呕吐或者拉肚子？",
                "最近有没有吃什么特别的东西？",
                "以前有胃病吗？"
            ],
            "cough": [
                "咳嗽多久了？有痰吗？",
                "是干咳还是有痰？痰是什么颜色？",
                "有没有发烧或者胸痛？",
                "最近有没有感冒或者受凉？",
                "之前有哮喘或者支气管炎吗？"
            ],
            "shortness_of_breath": [
                "是活动的时候喘，还是休息的时候也喘？",
                "有没有胸闷或者胸痛？",
                "以前有心脏病或者肺病吗？",
                "最近有没有感冒或者发烧？",
                "睡觉的时候需要垫高枕头吗？"
            ],
            "insomnia": [
                "是睡不着还是容易醒？醒了还能睡吗？",
                "最近有没有什么烦心事？",
                "白天精神怎么样？",
                "有没有在吃什么药？",
                "以前有睡眠问题吗？"
            ],
            "fatigue": [
                "是最近才感到累，还是有一段时间了？",
                "休息之后能缓解吗？",
                "有没有其他不舒服？比如头晕、心慌？",
                "最近吃饭怎么样？",
                "以前有贫血或者其他病吗？"
            ],
            "appetite_loss": [
                "是不想吃还是吃不下？",
                "有没有恶心、呕吐或者胃痛？",
                "最近体重有没有变化？",
                "有没有在吃什么药？",
                "以前有胃病吗？"
            ],
            "constipation": [
                "便秘多久了？几天一次？",
                "有没有肚子痛或者腹胀？",
                "最近喝水多吗？吃蔬菜怎么样？",
                "有没有在吃什么药？",
                "以前有便秘的问题吗？"
            ],
            "urinary_problems": [
                "是尿频、尿急还是尿痛？",
                "有没有尿色变深或者尿血？",
                "有没有发热或者腰痛？",
                "以前有前列腺或者膀胱问题吗？",
                "最近喝水多吗？"
            ],
            "visual_problems": [
                "是看不清楚、重影还是其他问题？",
                "是突然出现的还是慢慢出现的？",
                "有没有眼睛痛或者头痛？",
                "以前有白内障或者青光眼吗？",
                "最近有没有检查过视力？"
            ],
            "hearing_problems": [
                "是听不清、耳鸣还是其他问题？",
                "是突然出现的还是慢慢出现的？",
                "有没有耳朵痛或者流脓？",
                "最近有没有感冒或者耳朵进水？",
                "以前有听力问题吗？"
            ],
            "general": [
                "这个症状多久了？",
                "是第一次出现还是以前也有过？",
                "有什么情况下会加重吗？",
                "最近有没有吃什么新药？",
                "除了这个还有其他不舒服吗？"
            ]
        }
    
    def _load_symptom_keywords(self) -> Dict[str, List[str]]:
        """加载症状关键词映射"""
        return {
            "headache": ["头痛", "头疼", "头胀", "太阳穴痛", "脑袋痛", "头顶痛"],
            "dizziness": ["头晕", "眩晕", "头昏", "头重脚轻", "天旋地转", "晕乎乎"],
            "foot_numbness": ["脚麻", "腿麻", "脚木", "麻", "手脚麻", "腿木"],
            "chest_pain": ["胸痛", "胸闷", "胸口痛", "心口痛", "胸口闷"],
            "joint_pain": ["关节痛", "膝盖痛", "肩痛", "手痛", "腿痛", "骨头痛", "关节疼"],
            "back_pain": ["腰痛", "背痛", "腰疼", "脊梁骨痛", "腰酸痛", "背疼"],
            "stomachache": ["肚子痛", "胃痛", "腹痛", "肚子疼", "胃不舒服", "肚子痛"],
            "cough": ["咳嗽", "干咳", "咳嗽", "痰多", "咳"],
            "shortness_of_breath": ["喘", "气促", "气短", "呼吸困难", "气不够", "喘不过气"],
            "insomnia": ["睡不着", "失眠", "睡不好", "难入睡", "易醒", "睡眠不好"],
            "fatigue": ["累", "疲劳", "乏力", "没力气", "精神不好", "疲倦"],
            "appetite_loss": ["没胃口", "不想吃", "吃不下", "食欲差", "不想吃饭"],
            "constipation": ["便秘", "拉不出", "大便硬", "排便困难", "便结"],
            "urinary_problems": ["尿频", "尿急", "尿痛", "尿多", "小便不舒服", "尿不出"],
            "visual_problems": ["看不清楚", "视力差", "眼睛花", "重影", "眼瞎"],
            "hearing_problems": ["听不清", "耳聋", "耳鸣", "耳朵响", "听力差"]
        }
    
    def classify_symptom(self, user_question: str) -> str:
        """
        识别症状类型
        
        Args:
            user_question: 用户描述的症状
            
        Returns:
            症状类型
        """
        if not user_question:
            return "general"
        
        user_question_lower = user_question.lower()
        print(f"[DEBUG] 识别症状: '{user_question}'")
        
        # 优先匹配更具体的症状
        for symptom_type, keywords in self.symptom_keywords.items():
            for keyword in keywords:
                if keyword in user_question_lower:
                    print(f"[DEBUG] 匹配到症状: {symptom_type}, 关键词: {keyword}")
                    return symptom_type
        
        print(f"[DEBUG] 未识别到特定症状，使用通用模式")
        return "general"
    
    def start_interview(self, user_question: str, user_context: Optional[UserContext] = None) -> Dict[str, Any]:
        """
        开始问诊
        
        Args:
            user_question: 用户的问题/症状描述
            user_context: 用户上下文（病史、用药等）
            
        Returns:
            包含症状类型和第一个问题的字典
        """
        symptom_type = self.classify_symptom(user_question)
        
        # 获取第一个问题
        templates = self.symptom_templates.get(symptom_type, self.symptom_templates["general"])
        first_question = templates[0] if templates else "请告诉我更多关于您的症状。"
        
        # 如果有用户上下文，可以个性化问题
        if user_context and user_context.diseases:
            if "高血压" in user_context.diseases and symptom_type == "dizziness":
                first_question = "除了头晕，最近血压怎么样？有没有按时吃药？"
            elif "糖尿病" in user_context.diseases and symptom_type == "foot_numbness":
                first_question = "脚麻有多久了？最近血糖控制得怎么样？"
            elif "心脏病" in user_context.diseases and symptom_type == "chest_pain":
                first_question = "胸痛多久了？有没有按时吃心脏病的药？"
            elif "哮喘" in user_context.diseases and symptom_type == "cough":
                first_question = "咳嗽多久了？最近有没有用哮喘药？"
        
        print(f"[DEBUG] 症状类型: {symptom_type}, 第一个问题: {first_question}")
        
        return {
            "symptom_type": symptom_type,
            "first_question": first_question
        }
    
    def get_next_question(
        self,
        qa_history: List[QAPair],
        user_context: Optional[UserContext],
        symptom_type: str
    ) -> Dict[str, Any]:
        """
        获取下一个追问问题
        
        Args:
            qa_history: 历史问答对
            user_context: 用户上下文
            symptom_type: 症状类型
            
        Returns:
            包含下一个问题和是否应该停止的字典
        """
        templates = self.symptom_templates.get(symptom_type, self.symptom_templates["general"])
        
        # 当前已有问答数量
        qa_count = len(qa_history)
        
        # 超过5个问题就停止
        if qa_count >= 5:
            return {
                "next_question": None,
                "should_stop": True
            }
        
        # 检查是否应该提前停止
        should_stop = self._should_stop_early(qa_history)
        if should_stop:
            return {
                "next_question": None,
                "should_stop": True
            }
        
        # 获取下一个模板问题
        if qa_count < len(templates):
            next_question = templates[qa_count]
        else:
            next_question = "还有其他需要补充的吗？"
        
        # 个性化问题
        next_question = self._personalize_question(next_question, qa_history, user_context)
        
        print(f"[DEBUG] 第{qa_count+1}个问题: {next_question}")
        
        return {
            "next_question": next_question,
            "should_stop": False
        }
    
    def _should_stop_early(self, qa_history: List[QAPair]) -> bool:
        """
        判断是否应该提前停止追问
        
        检查用户是否回答"不知道"、"不清楚"等次数过多
        """
        stop_keywords = ["不知道", "不清楚", "没有", "不记得", "没有了"]
        stop_count = 0
        
        for qa in qa_history:
            answer = qa.answer.lower()
            for keyword in stop_keywords:
                if keyword in answer:
                    stop_count += 1
                    break
        
        # 如果有2个以上"不知道"类型的回答，就提前停止
        return stop_count >= 2
    
    def _personalize_question(
        self,
        question: str,
        qa_history: List[QAPair],
        user_context: Optional[UserContext]
    ) -> str:
        """
        个性化问题
        根据已有回答和用户上下文调整问题
        """
        if not user_context:
            return question
        
        # 这里可以添加更多个性化逻辑
        # 例如根据之前的回答追问更具体的问题
        
        return question
    
    def get_health_info(self, symptom: str, symptom_type: str = None) -> str:
        """
        获取权威健康信息
        
        Args:
            symptom: 症状关键词（可以是中文或英文）
            symptom_type: 症状类型（可选，用于更精确的搜索）
        
        Returns:
            格式化的健康信息文本
        """
        try:
            # 先尝试使用症状类型作为英文关键词搜索
            search_keyword = symptom_type if symptom_type else symptom
            
            # 从关键词映射中获取英文关键词
            english_keywords = {
                "headache": "headache",
                "dizziness": "dizziness",
                "foot_numbness": "numbness",
                "chest_pain": "chest pain",
                "joint_pain": "joint pain",
                "back_pain": "back pain",
                "stomachache": "stomach pain",
                "cough": "cough",
                "shortness_of_breath": "shortness of breath",
                "insomnia": "insomnia",
                "fatigue": "fatigue",
                "appetite_loss": "loss of appetite",
                "constipation": "constipation",
                "urinary_problems": "urinary problems",
                "visual_problems": "vision problems",
                "hearing_problems": "hearing problems"
            }
            
            english_keyword = english_keywords.get(symptom_type, symptom)
            
            # 使用MedlinePlus搜索
            result = medlineplus_service.search_health_topic(english_keyword)
            
            if result and result.get('results'):
                # 构建回复
                disclaimer = "\n\n⚠️ **重要提醒**：以上信息仅供参考，不能替代专业医疗建议。如有疑问，请咨询医生。"
                
                response = []
                response.append(f"📚 **关于「{symptom}」的参考信息**\n")
                response.append(f"来源：{result['source']}\n")
                
                for i, item in enumerate(result['results'][:2], 1):
                    response.append(f"\n**{i}. {item['title']}**")
                    response.append(f"\n{item['summary']}")
                    if item['url']:
                        response.append(f"\n🔗 详情：{item['url']}")
                
                response.append(disclaimer)
                return ''.join(response)
            else:
                # 降级方案
                return f"""关于「{symptom}」，建议您：

1. 尽快咨询专业医生进行诊断
2. 不要自行用药
3. 保持观察症状变化

⚠️ 以上信息仅供参考，如有疑问请及时就医。"""
        
        except Exception as e:
            print(f"[ERROR] 获取健康信息失败: {e}")
            return f"抱歉，获取健康信息时出现错误。建议您直接咨询专业医生。"
