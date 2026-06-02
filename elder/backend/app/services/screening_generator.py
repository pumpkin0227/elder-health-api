"""
快速筛查问题生成器
根据用户病史和用药生成个性化筛查问题
"""
from typing import List, Optional
import random

from ..models import UserContext


class ScreeningQuestionGenerator:
    """快速筛查问题生成器"""
    
    def __init__(self):
        # 疾病对应的问题模板
        self.disease_questions = {
            "高血压": [
                "您今天早上量血压了吗？数值是多少？",
                "最近有没有头晕或者头痛？",
                "有没有按时吃降压药？",
                "有没有感觉胸口闷或者心慌？"
            ],
            "糖尿病": [
                "最近血糖控制得怎么样？",
                "有没有感觉口渴或者多尿？",
                "双脚有没有麻木或者刺痛感？",
                "有没有按时吃药或者打胰岛素？"
            ],
            "心脏病": [
                "最近有没有胸痛或者胸闷？",
                "走路或者活动时会不会气短？",
                "有没有按时吃心脏病的药？",
                "有没有下肢水肿？"
            ],
            "关节炎": [
                "今天关节疼不疼？",
                "早晨起来关节有没有僵硬？",
                "有没有按时吃止痛药或者贴膏药？",
                "活动有没有受影响？"
            ],
            "骨质疏松": [
                "最近有没有腰酸背痛？",
                "有没有摔过或者撞到哪里？",
                "有没有补充钙片和维生素D？",
                "有没有喝牛奶或者吃含钙多的食物？"
            ],
            "哮喘": [
                "最近有没有咳嗽或者喘？",
                "有没有按时用哮喘药？",
                "有没有接触到过敏的东西？",
                "呼吸有没有困难？"
            ]
        }
        
        # 通用问题
        self.general_questions = [
            "您今天整体感觉怎么样？",
            "昨晚睡得好不好？",
            "有没有按时吃早餐？",
            "今天有没有出门活动活动？",
            "心情怎么样？有没有不开心？"
        ]
        
        # 药物副作用相关问题
        self.medication_questions = [
            "吃药后有没有不舒服？",
            "有没有恶心或者想吐？",
            "有没有起疹子或者皮肤痒？",
            "有没有感觉头晕或者想睡觉？"
        ]
    
    def generate_questions(self, user_context: Optional[UserContext], count: int = 5) -> List[str]:
        """
        生成筛查问题
        
        Args:
            user_context: 用户上下文
            count: 生成问题数量
            
        Returns:
            问题列表
        """
        questions = []
        
        if user_context:
            # 根据疾病生成问题
            for disease in user_context.diseases or []:
                if disease in self.disease_questions:
                    disease_qs = self.disease_questions[disease]
                    # 每个疾病最多选2个问题
                    selected = random.sample(disease_qs, min(2, len(disease_qs)))
                    questions.extend(selected)
            
            # 如果有用药，添加药物相关问题
            if user_context.medications:
                medication_qs = random.sample(self.medication_questions, min(2, len(self.medication_questions)))
                questions.extend(medication_qs)
        
        # 补充通用问题
        if len(questions) < count:
            needed = count - len(questions)
            general_qs = random.sample(self.general_questions, min(needed, len(self.general_questions)))
            questions.extend(general_qs)
        
        # 打乱顺序并限制数量
        random.shuffle(questions)
        questions = questions[:count]
        
        # 如果还是不够，补充默认问题
        while len(questions) < count:
            default_questions = [
                "您今天感觉怎么样？",
                "有没有哪里不舒服？",
                "昨晚休息得好不好？",
                "今天有没有按时吃饭？"
            ]
            questions.append(random.choice(default_questions))
        
        return questions
