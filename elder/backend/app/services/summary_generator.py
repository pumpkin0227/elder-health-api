"""
结构化摘要生成器
生成完整的问诊摘要
"""
from typing import Dict, Any, List, Optional
from datetime import datetime

from ..models import SocraticSession, QAPair, UserContext
from .risk_engine import RiskEngine


class SummaryGenerator:
    """摘要生成器"""
    
    def __init__(self):
        self.risk_engine = RiskEngine()
    
    def generate_summary(
        self,
        session: SocraticSession,
        qa_pairs: List[QAPair],
        user_context: Optional[UserContext]
    ) -> Dict[str, Any]:
        """
        生成结构化摘要
        
        Args:
            session: 问诊会话
            qa_pairs: 问答对
            user_context: 用户上下文
            
        Returns:
            摘要字典
        """
        # 生成摘要文本
        summary_text = self._generate_summary_text(session, qa_pairs, user_context)
        
        # 生成建议行动
        recommended_action = self._generate_recommendation(session, qa_pairs, user_context)
        
        return {
            "summary": summary_text,
            "recommended_action": recommended_action
        }
    
    def _generate_summary_text(
        self,
        session: SocraticSession,
        qa_pairs: List[QAPair],
        user_context: Optional[UserContext]
    ) -> str:
        """生成摘要文本"""
        parts = []
        
        # 开头
        if session.mode == "screening":
            parts.append("【快速筛查记录】")
        else:
            parts.append(f"【症状问诊记录 - {self._get_symptom_type_name(session.symptom_type)}】")
        
        # 原始问题
        if session.original_question:
            parts.append(f"主诉：{session.original_question}")
        
        # 问答记录
        parts.append("\n问答记录：")
        for qa in qa_pairs:
            parts.append(f"Q{qa.question_order}: {qa.question}")
            parts.append(f"A{qa.question_order}: {qa.answer}")
        
        # 风险标记
        if session.risk_flags:
            parts.append("\n⚠️ 风险提示：")
            for risk in session.risk_flags:
                parts.append(f"- {self.risk_engine.get_risk_description(risk)}")
        
        return "\n".join(parts)
    
    def _generate_recommendation(
        self,
        session: SocraticSession,
        qa_pairs: List[QAPair],
        user_context: Optional[UserContext]
    ) -> str:
        """生成建议行动"""
        recommendations = []
        
        # 检查风险
        if "emergency" in session.risk_flags:
            recommendations.append("⚠️ 紧急情况！请立即就医或拨打急救电话！")
        
        if "fall_risk" in session.risk_flags:
            recommendations.append("⚠️ 有跌倒风险，请家人多加关注，确保家中环境安全")
        
        if "cognitive_risk" in session.risk_flags:
            recommendations.append("⚠️ 建议关注认知状态，必要时就医检查")
        
        if "medication_risk" in session.risk_flags:
            recommendations.append("⚠️ 可能存在药物副作用，建议咨询医生或药师")
        
        # 通用建议
        if not recommendations:
            if session.mode == "screening":
                recommendations.append("筛查完成，整体情况良好，继续保持健康的生活方式")
            else:
                recommendations.append("问诊完成，建议继续观察，如症状加重或持续请及时就医")
        
        # 添加就医建议
        recommendations.append("如有任何疑虑或症状加重，请及时咨询医生或就医")
        
        return "\n".join(recommendations)
    
    def _get_symptom_type_name(self, symptom_type: str) -> str:
        """获取症状类型的中文名称"""
        names = {
            "headache": "头痛",
            "dizziness": "头晕",
            "foot_numbness": "脚麻",
            "chest_pain": "胸痛",
            "joint_pain": "关节痛",
            "back_pain": "背痛",
            "general": "一般症状"
        }
        return names.get(symptom_type, "症状")
