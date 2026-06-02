"""
苏格拉底健康问诊官 - 定时任务调度器
负责定时触发快速筛查
"""
import asyncio
import uuid
from datetime import datetime, time
from typing import Dict, List, Optional
import os
from dotenv import load_dotenv

from apscheduler.schedulers.background import BackgroundScheduler
from apscheduler.triggers.cron import CronTrigger

from app.database import get_db_connection
from app.dao import SocraticSessionDAO, UserContextDAO, QAPairDAO
from app.models import SocraticSession, QAPair, UserContext
from app.services.screening_generator import ScreeningQuestionGenerator
from app.services.risk_engine import RiskEngine
from app.services.summary_generator import SummaryGenerator
from app.services.push_service import PushService

load_dotenv()


class ScreeningScheduler:
    """快速筛查定时调度器"""
    
    def __init__(self):
        self.scheduler = BackgroundScheduler()
        self._running = False
        self.push_service = PushService()
        self.question_generator = ScreeningQuestionGenerator()
        self.risk_engine = RiskEngine()
        self.summary_generator = SummaryGenerator()
    
    def start(self):
        """启动调度器"""
        if self._running:
            return
        self._running = True
        self.scheduler.start()
        print("[OK] 快速筛查调度器已启动")
    
    def stop(self):
        """停止调度器"""
        if not self._running:
            return
        self._running = False
        self.scheduler.shutdown(wait=False)
        print("[INFO] 快速筛查调度器已停止")
    
    def add_daily_screening(self, hour: int = 10, minute: int = 0):
        """添加每日筛查任务
        
        Args:
            hour: 执行小时（24小时制）
            minute: 执行分钟
        """
        trigger = CronTrigger(hour=hour, minute=minute)
        self.scheduler.add_job(
            func=self._run_daily_screening,
            trigger=trigger,
            id="daily_quick_screening",
            replace_existing=True,
        )
        print(f"[OK] 已添加每日筛查任务：每天 {hour:02d}:{minute:02d} 执行")
    
    def add_user_screening(self, user_id: str, hour: int = 10, minute: int = 0):
        """为特定用户添加筛查任务"""
        trigger = CronTrigger(hour=hour, minute=minute)
        self.scheduler.add_job(
            func=self._run_user_screening,
            trigger=trigger,
            id=f"screening_{user_id}",
            replace_existing=True,
            args=[user_id],
        )
        print(f"[OK] 已为用户 {user_id} 添加筛查任务：每天 {hour:02d}:{minute:02d} 执行")
    
    def remove_user_screening(self, user_id: str):
        """移除用户的筛查任务"""
        job_id = f"screening_{user_id}"
        if self.scheduler.get_job(job_id):
            self.scheduler.remove_job(job_id)
            print(f"[OK] 已移除用户 {user_id} 的筛查任务")
    
    def _run_daily_screening(self):
        """执行每日筛查（所有用户）"""
        print(f"\n[SCREENING] 开始执行每日快速筛查 - {datetime.now()}")
        
        try:
            # 获取所有用户上下文
            user_contexts = self._get_all_user_contexts()
            
            for user_context in user_contexts:
                asyncio.run(self._process_screening(user_context))
                
        except Exception as e:
            print(f"[ERROR] 每日筛查失败: {e}")
            import traceback
            traceback.print_exc()
    
    def _run_user_screening(self, user_id: str):
        """为特定用户执行筛查"""
        print(f"\n[SCREENING] 开始为用户 {user_id} 执行快速筛查 - {datetime.now()}")
        
        try:
            user_context_dao = UserContextDAO()
            user_context = user_context_dao.get_user_context(user_id)
            
            if user_context:
                asyncio.run(self._process_screening(user_context))
            else:
                print(f"[WARN] 用户 {user_id} 没有配置上下文，跳过筛查")
                
        except Exception as e:
            print(f"[ERROR] 用户 {user_id} 筛查失败: {e}")
            import traceback
            traceback.print_exc()
    
    async def _process_screening(self, user_context: UserContext):
        """处理单个用户的筛查"""
        user_id = user_context.user_id
        user_name = user_context.user_name or "老人"
        
        print(f"[PROCESS] 开始处理用户 {user_id} ({user_name}) 的筛查")
        
        try:
            # 创建会话
            session = SocraticSession(
                session_id=str(uuid.uuid4()),
                user_id=user_id,
                mode="screening",
                original_question="每日健康筛查",
                created_at=datetime.now(),
                updated_at=datetime.now()
            )
            
            session_dao = SocraticSessionDAO()
            session = session_dao.create_session(session)
            
            # 生成筛查问题
            questions = self.question_generator.generate_questions(user_context=user_context, count=3)
            
            # 模拟回答（实际应用中应该等待用户回答）
            # 这里我们简化处理，标记会话为待处理
            qa_pairs = []
            risk_flags = []
            
            for i, question in enumerate(questions):
                qa = QAPair(
                    session_id=session.session_id,
                    question=question,
                    answer="",
                    question_order=i + 1,
                    created_at=datetime.now()
                )
                
                qa_dao = QAPairDAO()
                qa = qa_dao.create_qa_pair(qa)
                qa_pairs.append(qa)
            
            # 生成摘要
            summary_result = self.summary_generator.generate_summary(
                session=session,
                qa_pairs=qa_pairs,
                user_context=user_context
            )
            
            session.summary = summary_result.get("summary", "每日健康筛查完成")
            session.recommended_action = summary_result.get("recommended_action", "")
            session.is_completed = True
            
            session_dao.update_session(session)
            
            # 推送到子女端
            risk_names = {
                "fall_risk": "跌倒风险",
                "cognitive_risk": "认知下降风险",
                "medication_risk": "药物副作用风险",
                "emergency": "紧急情况"
            }
            
            risk_flags = session.risk_flags or []
            
            if risk_flags:
                risk_text = ", ".join([risk_names.get(r, r) for r in risk_flags])
                
                await self.push_service.send_to_child(
                    user_id=user_id,
                    title=f"[ALERT] {user_name} 健康预警",
                    content=f"快速筛查发现风险：{risk_text}。建议及时关注。",
                    extra={
                        "session_id": session.session_id,
                        "risk_flags": risk_flags,
                        "summary": session.summary
                    }
                )
                
                print(f"[PUSH] 已推送风险预警给 {user_id} 的子女")
            
            print(f"[DONE] 用户 {user_id} 筛查完成，会话ID: {session.session_id}")
            
        except Exception as e:
            print(f"[ERROR] 处理用户 {user_id} 筛查失败: {e}")
            import traceback
            traceback.print_exc()
    
    def _get_all_user_contexts(self) -> List[UserContext]:
        """获取所有用户上下文"""
        user_context_dao = UserContextDAO()
        return user_context_dao.get_all_user_contexts()


# 全局调度器实例
screening_scheduler = ScreeningScheduler()


def init_scheduler():
    """初始化调度器（在应用启动时调用）"""
    from dotenv import load_dotenv
    load_dotenv()
    
    hour = int(os.getenv("SCREENING_HOUR", "10"))
    minute = int(os.getenv("SCREENING_MINUTE", "0"))
    
    screening_scheduler.start()
    screening_scheduler.add_daily_screening(hour=hour, minute=minute)
    return screening_scheduler


def shutdown_scheduler():
    """关闭调度器（在应用关闭时调用）"""
    screening_scheduler.stop()
