"""
苏格拉底健康问诊官 - API Schemas
使用Pydantic定义请求和响应数据结构
"""
from pydantic import BaseModel, Field
from typing import List, Optional, Dict, Any
from datetime import datetime


class StartSessionRequest(BaseModel):
    """开始问诊会话的请求"""
    user_id: str = Field(..., description="用户ID")
    original_question: Optional[str] = Field(None, description="用户原始问题/症状描述")
    mode: str = Field("symptom_followup", description="模式: symptom_followup 或 screening")


class StartSessionResponse(BaseModel):
    """开始会话的响应"""
    session_id: str = Field(..., description="会话ID")
    first_question: str = Field(..., description="第一个追问问题")
    symptom_type: Optional[str] = Field(None, description="识别的症状类型")


class AnswerRequest(BaseModel):
    """回答问题的请求"""
    session_id: str = Field(..., description="会话ID")
    answer: str = Field(..., description="用户的回答")
    thinking_time: Optional[float] = Field(None, description="思考时间（秒）")


class AnswerResponse(BaseModel):
    """回答问题的响应"""
    next_question: Optional[str] = Field(None, description="下一个追问问题，为空表示会话结束")
    is_completed: bool = Field(..., description="会话是否已完成")
    risk_flags: List[str] = Field(default_factory=list, description="检测到的风险标记")
    summary: Optional[str] = Field(None, description="会话摘要（仅在完成时返回）")
    recommended_action: Optional[str] = Field(None, description="建议行动（仅在完成时返回）")
    needs_push: bool = Field(False, description="是否需要推送给子女")


class QAPairResponse(BaseModel):
    """问答对响应"""
    question: str = Field(..., description="问题")
    answer: str = Field(..., description="回答")
    question_order: int = Field(..., description="问题序号")
    thinking_time: Optional[float] = Field(None, description="思考时间")
    created_at: datetime = Field(..., description="创建时间")


class SessionSummaryResponse(BaseModel):
    """会话摘要响应"""
    session_id: str = Field(..., description="会话ID")
    user_id: str = Field(..., description="用户ID")
    mode: str = Field(..., description="模式")
    original_question: Optional[str] = Field(None, description="原始问题")
    symptom_type: Optional[str] = Field(None, description="症状类型")
    qa_pairs: List[QAPairResponse] = Field(default_factory=list, description="问答历史")
    risk_flags: List[str] = Field(default_factory=list, description="风险标记")
    summary: str = Field(..., description="摘要")
    recommended_action: str = Field(..., description="建议行动")
    is_completed: bool = Field(..., description="是否完成")
    pushed_to_child: bool = Field(..., description="是否已推送给子女")
    created_at: datetime = Field(..., description="创建时间")


class UserContextRequest(BaseModel):
    """用户上下文更新请求"""
    user_id: str = Field(..., description="用户ID")
    diseases: Optional[List[str]] = Field(default_factory=list, description="疾病列表")
    medications: Optional[List[str]] = Field(default_factory=list, description="用药列表")
    allergies: Optional[List[str]] = Field(default_factory=list, description="过敏列表")
    age: Optional[int] = Field(None, description="年龄")
    gender: Optional[str] = Field(None, description="性别")
    notes: Optional[str] = Field("", description="备注")


class UserContextResponse(BaseModel):
    """用户上下文响应"""
    user_id: str = Field(..., description="用户ID")
    diseases: List[str] = Field(default_factory=list, description="疾病列表")
    medications: List[str] = Field(default_factory=list, description="用药列表")
    allergies: List[str] = Field(default_factory=list, description="过敏列表")
    age: Optional[int] = Field(None, description="年龄")
    gender: Optional[str] = Field(None, description="性别")
    notes: str = Field("", description="备注")
    updated_at: datetime = Field(..., description="更新时间")


class ScreeningQuestionsRequest(BaseModel):
    """生成筛查问题请求"""
    user_id: str = Field(..., description="用户ID")
    count: int = Field(5, description="生成问题数量", ge=3, le=10)


class ScreeningQuestionsResponse(BaseModel):
    """筛查问题响应"""
    questions: List[str] = Field(..., description="问题列表")


class MarkPushedRequest(BaseModel):
    """标记推送请求"""
    session_id: str = Field(..., description="会话ID")


class MarkPushedResponse(BaseModel):
    """标记推送响应"""
    success: bool = Field(..., description="是否成功")
    message: str = Field(..., description="消息")
