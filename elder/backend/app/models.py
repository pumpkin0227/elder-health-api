"""
苏格拉底健康问诊官 - 数据模型
定义所有数据库表的结构和数据访问对象
"""
from dataclasses import dataclass, field
from typing import List, Optional, Dict, Any
from datetime import datetime
import json


@dataclass
class QAPair:
    """
    问答记录数据模型
    存储每一轮的问题和回答
    """
    id: Optional[int] = None
    session_id: str = ""
    question: str = ""
    answer: str = ""
    question_order: int = 0
    thinking_time: Optional[float] = None  # 回答思考时间（秒）
    created_at: datetime = field(default_factory=datetime.now)
    
    def to_dict(self) -> Dict[str, Any]:
        """转换为字典用于JSON序列化"""
        return {
            "id": self.id,
            "session_id": self.session_id,
            "question": self.question,
            "answer": self.answer,
            "question_order": self.question_order,
            "thinking_time": self.thinking_time,
            "created_at": self.created_at.isoformat()
        }
    
    @classmethod
    def from_dict(cls, data: Dict[str, Any]) -> "QAPair":
        """从字典创建对象"""
        return cls(
            id=data.get("id"),
            session_id=data.get("session_id", ""),
            question=data.get("question", ""),
            answer=data.get("answer", ""),
            question_order=data.get("question_order", 0),
            thinking_time=data.get("thinking_time"),
            created_at=datetime.fromisoformat(data["created_at"]) if data.get("created_at") else datetime.now()
        )


@dataclass
class SocraticSession:
    """
    苏格拉底问诊会话数据模型
    存储整个问诊流程的信息
    """
    session_id: str = ""
    user_id: str = ""
    mode: str = "symptom_followup"  # "symptom_followup" 或 "screening"
    original_question: str = ""
    symptom_type: str = ""
    risk_flags: List[str] = field(default_factory=list)
    summary: str = ""
    recommended_action: str = ""
    is_completed: bool = False
    pushed_to_child: bool = False
    created_at: datetime = field(default_factory=datetime.now)
    updated_at: datetime = field(default_factory=datetime.now)
    
    # 关联的问答对（内存中使用，不直接存数据库）
    qa_pairs: List[QAPair] = field(default_factory=list)
    
    def to_dict(self) -> Dict[str, Any]:
        """转换为字典用于JSON序列化"""
        return {
            "session_id": self.session_id,
            "user_id": self.user_id,
            "mode": self.mode,
            "original_question": self.original_question,
            "symptom_type": self.symptom_type,
            "risk_flags": self.risk_flags,
            "summary": self.summary,
            "recommended_action": self.recommended_action,
            "is_completed": self.is_completed,
            "pushed_to_child": self.pushed_to_child,
            "created_at": self.created_at.isoformat(),
            "updated_at": self.updated_at.isoformat(),
            "qa_pairs": [qa.to_dict() for qa in self.qa_pairs]
        }
    
    @classmethod
    def from_dict(cls, data: Dict[str, Any]) -> "SocraticSession":
        """从字典创建对象"""
        return cls(
            session_id=data.get("session_id", ""),
            user_id=data.get("user_id", ""),
            mode=data.get("mode", "symptom_followup"),
            original_question=data.get("original_question", ""),
            symptom_type=data.get("symptom_type", ""),
            risk_flags=data.get("risk_flags", []),
            summary=data.get("summary", ""),
            recommended_action=data.get("recommended_action", ""),
            is_completed=data.get("is_completed", False),
            pushed_to_child=data.get("pushed_to_child", False),
            created_at=datetime.fromisoformat(data["created_at"]) if data.get("created_at") else datetime.now(),
            updated_at=datetime.fromisoformat(data["updated_at"]) if data.get("updated_at") else datetime.now(),
            qa_pairs=[QAPair.from_dict(qa) for qa in data.get("qa_pairs", [])]
        )
    
    def add_qa_pair(self, question: str, answer: str, thinking_time: Optional[float] = None) -> QAPair:
        """添加一个问答对"""
        qa = QAPair(
            session_id=self.session_id,
            question=question,
            answer=answer,
            question_order=len(self.qa_pairs) + 1,
            thinking_time=thinking_time
        )
        self.qa_pairs.append(qa)
        return qa
    
    def to_summary_json(self) -> Dict[str, Any]:
        """生成结构化摘要JSON"""
        return {
            "session_id": self.session_id,
            "mode": self.mode,
            "original_question": self.original_question,
            "symptom_type": self.symptom_type,
            "qa_pairs": [{"q": qa.question, "a": qa.answer} for qa in self.qa_pairs],
            "summary": self.summary,
            "risk_flags": self.risk_flags,
            "recommended_action": self.recommended_action,
            "created_at": self.created_at.isoformat()
        }


@dataclass
class UserContext:
    """
    用户上下文数据模型
    存储用户的病史、用药等信息
    """
    user_id: str = ""
    diseases: List[str] = field(default_factory=list)
    medications: List[str] = field(default_factory=list)
    allergies: List[str] = field(default_factory=list)
    age: Optional[int] = None
    gender: Optional[str] = None
    notes: str = ""
    updated_at: datetime = field(default_factory=datetime.now)
    
    def to_dict(self) -> Dict[str, Any]:
        """转换为字典用于JSON序列化"""
        return {
            "user_id": self.user_id,
            "diseases": self.diseases,
            "medications": self.medications,
            "allergies": self.allergies,
            "age": self.age,
            "gender": self.gender,
            "notes": self.notes,
            "updated_at": self.updated_at.isoformat()
        }
    
    @classmethod
    def from_dict(cls, data: Dict[str, Any]) -> "UserContext":
        """从字典创建对象"""
        return cls(
            user_id=data.get("user_id", ""),
            diseases=data.get("diseases", []),
            medications=data.get("medications", []),
            allergies=data.get("allergies", []),
            age=data.get("age"),
            gender=data.get("gender"),
            notes=data.get("notes", ""),
            updated_at=datetime.fromisoformat(data["updated_at"]) if data.get("updated_at") else datetime.now()
        )


@dataclass
class RiskRule:
    """
    风险规则数据模型
    存储风险关键词和对应的风险类型
    """
    id: Optional[int] = None
    keyword: str = ""
    risk_type: str = ""  # "fall_risk", "cognitive_risk", "medication_risk", "emergency"
    severity: str = "medium"  # "low", "medium", "high"
    description: str = ""
    is_active: bool = True
    
    def to_dict(self) -> Dict[str, Any]:
        """转换为字典用于JSON序列化"""
        return {
            "id": self.id,
            "keyword": self.keyword,
            "risk_type": self.risk_type,
            "severity": self.severity,
            "description": self.description,
            "is_active": self.is_active
        }
    
    @classmethod
    def from_dict(cls, data: Dict[str, Any]) -> "RiskRule":
        """从字典创建对象"""
        return cls(
            id=data.get("id"),
            keyword=data.get("keyword", ""),
            risk_type=data.get("risk_type", ""),
            severity=data.get("severity", "medium"),
            description=data.get("description", ""),
            is_active=data.get("is_active", True)
        )
