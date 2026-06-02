"""
苏格拉底健康问诊官 - 数据访问层 (DAO)
实现所有数据库CRUD操作
"""
import sqlite3
import json
import uuid
from typing import List, Optional, Dict, Any
from datetime import datetime

from ..models import SocraticSession, QAPair, UserContext, RiskRule
from ..database import get_db_connection


class SocraticSessionDAO:
    """
    苏格拉底会话数据访问对象
    """
    
    @staticmethod
    def create_session(session: SocraticSession) -> SocraticSession:
        """
        创建新的问诊会话
        """
        if not session.session_id:
            session.session_id = str(uuid.uuid4())
        
        with get_db_connection() as conn:
            c = conn.cursor()
            
            c.execute('''
                INSERT INTO socratic_sessions 
                (session_id, user_id, mode, original_question, symptom_type, 
                 risk_flags, summary, recommended_action, is_completed, pushed_to_child)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ''', (
                session.session_id,
                session.user_id,
                session.mode,
                session.original_question,
                session.symptom_type,
                json.dumps(session.risk_flags),
                session.summary,
                session.recommended_action,
                1 if session.is_completed else 0,
                1 if session.pushed_to_child else 0
            ))
        
        return session
    
    @staticmethod
    def get_session(session_id: str) -> Optional[SocraticSession]:
        """
        根据ID获取会话
        """
        with get_db_connection() as conn:
            c = conn.cursor()
            c.execute('SELECT * FROM socratic_sessions WHERE session_id = ?', (session_id,))
            row = c.fetchone()
            
            if not row:
                return None
            
            session = SocraticSession(
                session_id=row['session_id'],
                user_id=row['user_id'],
                mode=row['mode'],
                original_question=row['original_question'] or "",
                symptom_type=row['symptom_type'] or "",
                risk_flags=json.loads(row['risk_flags'] or '[]'),
                summary=row['summary'] or "",
                recommended_action=row['recommended_action'] or "",
                is_completed=bool(row['is_completed']),
                pushed_to_child=bool(row['pushed_to_child']),
                created_at=datetime.fromisoformat(row['created_at']),
                updated_at=datetime.fromisoformat(row['updated_at'])
            )
            
            # 加载关联的问答对
            session.qa_pairs = QAPairDAO.get_qa_pairs_by_session(session_id)
            
            return session
    
    @staticmethod
    def get_user_sessions(user_id: str, limit: int = 20, offset: int = 0) -> List[SocraticSession]:
        """
        获取用户的所有会话
        """
        with get_db_connection() as conn:
            c = conn.cursor()
            c.execute('''
                SELECT * FROM socratic_sessions 
                WHERE user_id = ? 
                ORDER BY created_at DESC 
                LIMIT ? OFFSET ?
            ''', (user_id, limit, offset))
            rows = c.fetchall()
            
            sessions = []
            for row in rows:
                session = SocraticSession(
                    session_id=row['session_id'],
                    user_id=row['user_id'],
                    mode=row['mode'],
                    original_question=row['original_question'] or "",
                    symptom_type=row['symptom_type'] or "",
                    risk_flags=json.loads(row['risk_flags'] or '[]'),
                    summary=row['summary'] or "",
                    recommended_action=row['recommended_action'] or "",
                    is_completed=bool(row['is_completed']),
                    pushed_to_child=bool(row['pushed_to_child']),
                    created_at=datetime.fromisoformat(row['created_at']),
                    updated_at=datetime.fromisoformat(row['updated_at'])
                )
                sessions.append(session)
            
            return sessions
    
    @staticmethod
    def update_session(session: SocraticSession) -> bool:
        """
        更新会话信息
        """
        with get_db_connection() as conn:
            c = conn.cursor()
            
            c.execute('''
                UPDATE socratic_sessions 
                SET user_id = ?, mode = ?, original_question = ?, symptom_type = ?,
                    risk_flags = ?, summary = ?, recommended_action = ?, 
                    is_completed = ?, pushed_to_child = ?, updated_at = CURRENT_TIMESTAMP
                WHERE session_id = ?
            ''', (
                session.user_id,
                session.mode,
                session.original_question,
                session.symptom_type,
                json.dumps(session.risk_flags),
                session.summary,
                session.recommended_action,
                1 if session.is_completed else 0,
                1 if session.pushed_to_child else 0,
                session.session_id
            ))
            
            return c.rowcount > 0
    
    @staticmethod
    def add_risk_flag(session_id: str, risk_flag: str) -> bool:
        """
        添加风险标记
        """
        session = SocraticSessionDAO.get_session(session_id)
        if not session:
            return False
        
        if risk_flag not in session.risk_flags:
            session.risk_flags.append(risk_flag)
            return SocraticSessionDAO.update_session(session)
        return True
    
    @staticmethod
    def complete_session(session_id: str, summary: str, recommended_action: str) -> bool:
        """
        完成会话，生成摘要
        """
        with get_db_connection() as conn:
            c = conn.cursor()
            
            c.execute('''
                UPDATE socratic_sessions 
                SET summary = ?, recommended_action = ?, is_completed = 1, updated_at = CURRENT_TIMESTAMP
                WHERE session_id = ?
            ''', (summary, recommended_action, session_id))
            
            return c.rowcount > 0
    
    @staticmethod
    def mark_as_pushed(session_id: str) -> bool:
        """
        标记会话已推送给子女
        """
        with get_db_connection() as conn:
            c = conn.cursor()
            
            c.execute('''
                UPDATE socratic_sessions 
                SET pushed_to_child = 1, updated_at = CURRENT_TIMESTAMP
                WHERE session_id = ?
            ''', (session_id,))
            
            return c.rowcount > 0


class QAPairDAO:
    """
    问答记录数据访问对象
    """
    
    @staticmethod
    def create_qa_pair(qa: QAPair) -> QAPair:
        """
        创建新的问答记录
        """
        with get_db_connection() as conn:
            c = conn.cursor()
            
            c.execute('''
                INSERT INTO qa_pairs 
                (session_id, question, answer, question_order, thinking_time)
                VALUES (?, ?, ?, ?, ?)
            ''', (
                qa.session_id,
                qa.question,
                qa.answer,
                qa.question_order,
                qa.thinking_time
            ))
            
            qa.id = c.lastrowid
        
        return qa
    
    @staticmethod
    def get_qa_pairs_by_session(session_id: str) -> List[QAPair]:
        """
        获取会话的所有问答对
        """
        with get_db_connection() as conn:
            c = conn.cursor()
            c.execute('''
                SELECT * FROM qa_pairs 
                WHERE session_id = ? 
                ORDER BY question_order ASC
            ''', (session_id,))
            rows = c.fetchall()
            
            qa_pairs = []
            for row in rows:
                qa = QAPair(
                    id=row['id'],
                    session_id=row['session_id'],
                    question=row['question'],
                    answer=row['answer'],
                    question_order=row['question_order'],
                    thinking_time=row['thinking_time'],
                    created_at=datetime.fromisoformat(row['created_at'])
                )
                qa_pairs.append(qa)
            
            return qa_pairs
    
    @staticmethod
    def get_next_question_order(session_id: str) -> int:
        """
        获取下一个问题序号
        """
        with get_db_connection() as conn:
            c = conn.cursor()
            c.execute('''
                SELECT MAX(question_order) as max_order 
                FROM qa_pairs 
                WHERE session_id = ?
            ''', (session_id,))
            row = c.fetchone()
            
            max_order = row['max_order'] or 0
            return max_order + 1


class UserContextDAO:
    """
    用户上下文数据访问对象
    """
    
    @staticmethod
    def create_or_update_context(context: UserContext) -> UserContext:
        """
        创建或更新用户上下文
        """
        with get_db_connection() as conn:
            c = conn.cursor()
            
            # 先检查是否存在
            c.execute('SELECT user_id FROM user_context WHERE user_id = ?', (context.user_id,))
            exists = c.fetchone()
            
            if exists:
                # 更新
                c.execute('''
                    UPDATE user_context 
                    SET diseases = ?, medications = ?, allergies = ?, age = ?, gender = ?, 
                        notes = ?, updated_at = CURRENT_TIMESTAMP
                    WHERE user_id = ?
                ''', (
                    json.dumps(context.diseases),
                    json.dumps(context.medications),
                    json.dumps(context.allergies),
                    context.age,
                    context.gender,
                    context.notes,
                    context.user_id
                ))
            else:
                # 创建
                c.execute('''
                    INSERT INTO user_context 
                    (user_id, diseases, medications, allergies, age, gender, notes)
                    VALUES (?, ?, ?, ?, ?, ?, ?)
                ''', (
                    context.user_id,
                    json.dumps(context.diseases),
                    json.dumps(context.medications),
                    json.dumps(context.allergies),
                    context.age,
                    context.gender,
                    context.notes
                ))
        
        return context
    
    @staticmethod
    def get_context(user_id: str) -> Optional[UserContext]:
        """
        获取用户上下文
        """
        with get_db_connection() as conn:
            c = conn.cursor()
            c.execute('SELECT * FROM user_context WHERE user_id = ?', (user_id,))
            row = c.fetchone()
            
            if not row:
                return None
            
            return UserContext(
                user_id=row['user_id'],
                diseases=json.loads(row['diseases'] or '[]'),
                medications=json.loads(row['medications'] or '[]'),
                allergies=json.loads(row['allergies'] or '[]'),
                age=row['age'],
                gender=row['gender'],
                notes=row['notes'] or "",
                updated_at=datetime.fromisoformat(row['updated_at'])
            )
    
    @staticmethod
    def get_all_user_contexts() -> List[UserContext]:
        """
        获取所有用户上下文
        """
        with get_db_connection() as conn:
            c = conn.cursor()
            c.execute('SELECT * FROM user_context ORDER BY updated_at DESC')
            rows = c.fetchall()
            
            contexts = []
            for row in rows:
                context = UserContext(
                    user_id=row['user_id'],
                    diseases=json.loads(row['diseases'] or '[]'),
                    medications=json.loads(row['medications'] or '[]'),
                    allergies=json.loads(row['allergies'] or '[]'),
                    age=row['age'],
                    gender=row['gender'],
                    notes=row['notes'] or "",
                    updated_at=datetime.fromisoformat(row['updated_at'])
                )
                contexts.append(context)
            
            return contexts


class RiskRuleDAO:
    """
    风险规则数据访问对象
    """
    
    @staticmethod
    def get_all_rules() -> List[RiskRule]:
        """
        获取所有激活的风险规则
        """
        with get_db_connection() as conn:
            c = conn.cursor()
            c.execute('''
                SELECT * FROM risk_rules 
                WHERE is_active = 1 
                ORDER BY severity DESC, risk_type, keyword
            ''')
            rows = c.fetchall()
            
            rules = []
            for row in rows:
                rule = RiskRule(
                    id=row['id'],
                    keyword=row['keyword'],
                    risk_type=row['risk_type'],
                    severity=row['severity'],
                    description=row['description'] or "",
                    is_active=bool(row['is_active'])
                )
                rules.append(rule)
            
            return rules
    
    @staticmethod
    def get_rules_by_type(risk_type: str) -> List[RiskRule]:
        """
        根据类型获取风险规则
        """
        with get_db_connection() as conn:
            c = conn.cursor()
            c.execute('''
                SELECT * FROM risk_rules 
                WHERE risk_type = ? AND is_active = 1
                ORDER BY severity DESC, keyword
            ''', (risk_type,))
            rows = c.fetchall()
            
            rules = []
            for row in rows:
                rule = RiskRule(
                    id=row['id'],
                    keyword=row['keyword'],
                    risk_type=row['risk_type'],
                    severity=row['severity'],
                    description=row['description'] or "",
                    is_active=bool(row['is_active'])
                )
                rules.append(rule)
            
            return rules
    
    @staticmethod
    def create_rule(rule: RiskRule) -> RiskRule:
        """
        创建新的风险规则
        """
        with get_db_connection() as conn:
            c = conn.cursor()
            
            c.execute('''
                INSERT INTO risk_rules 
                (keyword, risk_type, severity, description, is_active)
                VALUES (?, ?, ?, ?, ?)
            ''', (
                rule.keyword,
                rule.risk_type,
                rule.severity,
                rule.description,
                1 if rule.is_active else 0
            ))
            
            rule.id = c.lastrowid
        
        return rule