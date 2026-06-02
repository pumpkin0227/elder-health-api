"""
苏格拉底健康问诊官 - API Endpoints
实现所有问诊相关的API接口
"""
from fastapi import APIRouter, HTTPException, Depends
import sqlite3
from typing import List, Optional
import uuid
import json

from ..schemas.socratic import (
    StartSessionRequest, StartSessionResponse,
    AnswerRequest, AnswerResponse,
    QAPairResponse, SessionSummaryResponse,
    UserContextRequest, UserContextResponse,
    ScreeningQuestionsRequest, ScreeningQuestionsResponse,
    MarkPushedRequest, MarkPushedResponse
)
from ..models import SocraticSession, QAPair, UserContext
from ..dao import SocraticSessionDAO, QAPairDAO, UserContextDAO, RiskRuleDAO
from ..database import get_db_dependency
from ..services.socratic_interviewer import SocraticInterviewer
from ..services.screening_generator import ScreeningQuestionGenerator
from ..services.risk_engine import RiskEngine
from ..services.summary_generator import SummaryGenerator
from ..services.push_service import PushService


router = APIRouter(tags=["苏格拉底问诊"])


@router.post("/start", response_model=StartSessionResponse)
async def start_session(
    request: StartSessionRequest,
    db: sqlite3.Connection = Depends(get_db_dependency)
):
    """
    开始新的问诊会话
    - 症状追问模式：根据用户描述的症状开始追问
    - 快速筛查模式：生成筛查问题
    """
    print(f"[DEBUG] 开始新会话: mode={request.mode}, question={request.original_question}")
    
    # 创建会话
    session = SocraticSession(
        user_id=request.user_id,
        mode=request.mode,
        original_question=request.original_question or ""
    )
    
    session = SocraticSessionDAO.create_session(session)
    print(f"[DEBUG] 会话已创建: {session.session_id}")
    
    # 获取用户上下文
    user_context = UserContextDAO.get_context(request.user_id)
    
    if request.mode == "symptom_followup":
        # 症状追问模式
        interviewer = SocraticInterviewer()
        result = interviewer.start_interview(
            user_question=request.original_question or "",
            user_context=user_context
        )
        
        print(f"[DEBUG] 症状识别: {result}")
        
        # 更新会话的症状类型
        session.symptom_type = result.get("symptom_type", "")
        SocraticSessionDAO.update_session(session)
        
        first_question = result.get("first_question", "请告诉我更多关于您的症状。")
        
        return StartSessionResponse(
            session_id=session.session_id,
            first_question=first_question,
            symptom_type=session.symptom_type
        )
    else:
        # 快速筛查模式
        generator = ScreeningQuestionGenerator()
        questions = generator.generate_questions(
            user_context=user_context,
            count=5
        )
        
        print(f"[DEBUG] 生成的筛查问题: {questions}")
        
        # 保存问题列表到会话，避免每次重新生成
        session.notes = json.dumps({"screening_questions": questions})
        SocraticSessionDAO.update_session(session)
        
        if questions:
            first_question = questions[0]
        else:
            first_question = "您今天感觉怎么样？"
        
        return StartSessionResponse(
            session_id=session.session_id,
            first_question=first_question,
            symptom_type=None
        )


@router.post("/answer", response_model=AnswerResponse)
async def submit_answer(
    request: AnswerRequest,
    db: sqlite3.Connection = Depends(get_db_dependency)
):
    """
    提交回答并获取下一个问题
    当收集足够信息后，会话会自动完成并返回摘要
    """
    print(f"[DEBUG] 收到回答: session_id={request.session_id}, answer={request.answer}")
    
    # 获取会话
    session = SocraticSessionDAO.get_session(request.session_id)
    if not session:
        raise HTTPException(status_code=404, detail="会话不存在")
    
    if session.is_completed:
        raise HTTPException(status_code=400, detail="会话已完成")
    
    print(f"[DEBUG] 当前会话状态: qa_pairs_count={len(session.qa_pairs)}, mode={session.mode}")
    
    # 获取用户上下文
    user_context = UserContextDAO.get_context(session.user_id)
    
    # 获取当前问题序号
    question_order = QAPairDAO.get_next_question_order(request.session_id)
    
    # 获取之前的问题（从会话历史中）
    prev_question = ""
    if session.qa_pairs:
        prev_question = session.qa_pairs[-1].question
    elif session.mode == "symptom_followup" and session.original_question:
        prev_question = f"关于您提到的'{session.original_question}'，第一个问题"
    else:
        prev_question = "第一个问题"
    
    # 创建问答记录
    qa = QAPair(
        session_id=request.session_id,
        question=prev_question,
        answer=request.answer,
        question_order=question_order,
        thinking_time=request.thinking_time
    )
    qa = QAPairDAO.create_qa_pair(qa)
    print(f"[DEBUG] 已保存问答记录: order={question_order}, question={prev_question}")
    
    # 检测风险
    risk_engine = RiskEngine()
    detected_risks = risk_engine.analyze_answer(request.answer, request.thinking_time)
    print(f"[DEBUG] 检测到的风险: {detected_risks}")
    
    # 添加风险标记到会话
    for risk in detected_risks:
        SocraticSessionDAO.add_risk_flag(request.session_id, risk)
    
    # 重新获取会话（包含最新的问答和风险）
    session = SocraticSessionDAO.get_session(request.session_id)
    
    # 判断是否需要继续追问
    max_questions = 5 if session.mode == "symptom_followup" else 5
    should_continue = len(session.qa_pairs) < max_questions
    
    print(f"[DEBUG] 会话进度: {len(session.qa_pairs)}/{max_questions}, should_continue={should_continue}")
    
    next_question = None
    is_completed = not should_continue
    summary = None
    recommended_action = None
    needs_push = False
    
    if should_continue:
        if session.mode == "symptom_followup":
            # 症状追问模式，生成下一个问题
            interviewer = SocraticInterviewer()
            result = interviewer.get_next_question(
                qa_history=session.qa_pairs,
                user_context=user_context,
                symptom_type=session.symptom_type
            )
            print(f"[DEBUG] 生成下一个问题: {result}")
            
            next_question = result.get("next_question")
            is_completed = result.get("should_stop", False)
        else:
            # 快速筛查模式，获取下一个问题（从保存的列表中）
            try:
                notes_data = json.loads(session.notes or "{}")
                questions = notes_data.get("screening_questions", [])
                print(f"[DEBUG] 使用保存的筛查问题: {questions}")
                
                if not questions:
                    # 如果没有保存的问题，重新生成
                    generator = ScreeningQuestionGenerator()
                    questions = generator.generate_questions(user_context=user_context, count=max_questions)
                    session.notes = json.dumps({"screening_questions": questions})
                    SocraticSessionDAO.update_session(session)
                    print(f"[DEBUG] 重新生成的筛查问题: {questions}")
                
                if len(session.qa_pairs) < len(questions):
                    next_question = questions[len(session.qa_pairs)]
                else:
                    is_completed = True
            except Exception as e:
                print(f"[ERROR] 获取筛查问题失败: {e}")
                is_completed = True
    
    print(f"[DEBUG] 最终状态: next_question={next_question}, is_completed={is_completed}")
    
    if is_completed:
        # 生成摘要
        summary_generator = SummaryGenerator()
        summary_result = summary_generator.generate_summary(
            session=session,
            qa_pairs=session.qa_pairs,
            user_context=user_context
        )
        summary = summary_result.get("summary", "")
        recommended_action = summary_result.get("recommended_action", "")
        print(f"[DEBUG] 生成的摘要: {summary}")
        
        # 更新会话
        SocraticSessionDAO.complete_session(
            session_id=request.session_id,
            summary=summary,
            recommended_action=recommended_action
        )
        
        # 触发推送（无论是风险预警还是筛查报告）
        needs_push = len(session.risk_flags) > 0 or session.mode == "quick_screening"
        if needs_push:
            # 触发推送（异步）
            try:
                import asyncio
                push_service = PushService()
                
                # 使用统一的推送方法
                asyncio.create_task(
                    push_service.send_screening_report(
                        user_id=session.user_id,
                        session_id=session.session_id,
                        summary=summary,
                        risk_flags=session.risk_flags,
                        recommended_action=recommended_action
                    )
                )
                
                # 标记为已推送
                SocraticSessionDAO.mark_as_pushed(session.session_id)
                
            except Exception as e:
                print(f"推送失败: {e}")
    
    # 重新获取会话以获取最新状态
    session = SocraticSessionDAO.get_session(request.session_id)
    
    return AnswerResponse(
        next_question=next_question,
        is_completed=is_completed,
        risk_flags=session.risk_flags,
        summary=summary,
        recommended_action=recommended_action,
        needs_push=needs_push
    )


@router.get("/session/{session_id}", response_model=SessionSummaryResponse)
async def get_session(
    session_id: str,
    db: sqlite3.Connection = Depends(get_db_dependency)
):
    """
    获取会话详情
    """
    session = SocraticSessionDAO.get_session(session_id)
    if not session:
        raise HTTPException(status_code=404, detail="会话不存在")
    
    # 转换问答对
    qa_responses = [
        QAPairResponse(
            question=qa.question,
            answer=qa.answer,
            question_order=qa.question_order,
            thinking_time=qa.thinking_time,
            created_at=qa.created_at
        )
        for qa in session.qa_pairs
    ]
    
    return SessionSummaryResponse(
        session_id=session.session_id,
        user_id=session.user_id,
        mode=session.mode,
        original_question=session.original_question,
        symptom_type=session.symptom_type,
        qa_pairs=qa_responses,
        risk_flags=session.risk_flags,
        summary=session.summary,
        recommended_action=session.recommended_action,
        is_completed=session.is_completed,
        pushed_to_child=session.pushed_to_child,
        created_at=session.created_at
    )


@router.get("/user/{user_id}/sessions", response_model=List[SessionSummaryResponse])
async def get_user_sessions(
    user_id: str,
    limit: int = 20,
    offset: int = 0,
    db: sqlite3.Connection = Depends(get_db_dependency)
):
    """
    获取用户的会话历史
    """
    sessions = SocraticSessionDAO.get_user_sessions(user_id, limit, offset)
    
    results = []
    for session in sessions:
        qa_responses = [
            QAPairResponse(
                question=qa.question,
                answer=qa.answer,
                question_order=qa.question_order,
                thinking_time=qa.thinking_time,
                created_at=qa.created_at
            )
            for qa in session.qa_pairs
        ]
        results.append(SessionSummaryResponse(
            session_id=session.session_id,
            user_id=session.user_id,
            mode=session.mode,
            original_question=session.original_question,
            symptom_type=session.symptom_type,
            qa_pairs=qa_responses,
            risk_flags=session.risk_flags,
            summary=session.summary,
            recommended_action=session.recommended_action,
            is_completed=session.is_completed,
            pushed_to_child=session.pushed_to_child,
            created_at=session.created_at
        ))
    
    return results


@router.post("/user-context", response_model=UserContextResponse)
async def update_user_context(
    request: UserContextRequest,
    db: sqlite3.Connection = Depends(get_db_dependency)
):
    """
    更新用户上下文（病史、用药等）
    """
    context = UserContext(
        user_id=request.user_id,
        diseases=request.diseases or [],
        medications=request.medications or [],
        allergies=request.allergies or [],
        age=request.age,
        gender=request.gender,
        notes=request.notes or ""
    )
    
    context = UserContextDAO.create_or_update_context(context)
    
    return UserContextResponse(
        user_id=context.user_id,
        diseases=context.diseases,
        medications=context.medications,
        allergies=context.allergies,
        age=context.age,
        gender=context.gender,
        notes=context.notes,
        updated_at=context.updated_at
    )


@router.get("/user-context/{user_id}", response_model=UserContextResponse)
async def get_user_context(
    user_id: str,
    db: sqlite3.Connection = Depends(get_db_dependency)
):
    """
    获取用户上下文
    """
    context = UserContextDAO.get_context(user_id)
    if not context:
        raise HTTPException(status_code=404, detail="用户上下文不存在")
    
    return UserContextResponse(
        user_id=context.user_id,
        diseases=context.diseases,
        medications=context.medications,
        allergies=context.allergies,
        age=context.age,
        gender=context.gender,
        notes=context.notes,
        updated_at=context.updated_at
    )


@router.post("/screening-questions", response_model=ScreeningQuestionsResponse)
async def generate_screening_questions(
    request: ScreeningQuestionsRequest,
    db: sqlite3.Connection = Depends(get_db_dependency)
):
    """
    生成快速筛查问题
    """
    user_context = UserContextDAO.get_context(request.user_id)
    
    generator = ScreeningQuestionGenerator()
    questions = generator.generate_questions(
        user_context=user_context,
        count=request.count
    )
    
    return ScreeningQuestionsResponse(questions=questions)


@router.post("/mark-pushed", response_model=MarkPushedResponse)
async def mark_session_pushed(
    request: MarkPushedRequest,
    db: sqlite3.Connection = Depends(get_db_dependency)
):
    """
    标记会话已推送给子女
    """
    success = SocraticSessionDAO.mark_as_pushed(request.session_id)
    
    if success:
        return MarkPushedResponse(
            success=True,
            message="已标记为推送"
        )
    else:
        raise HTTPException(status_code=404, detail="会话不存在")
