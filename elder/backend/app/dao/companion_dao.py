"""
虚拟共走伙伴 - DAO数据访问层
处理数据库操作
"""
import sqlite3
from typing import List, Optional, Dict, Any, Tuple
from datetime import datetime, timedelta
from app.models_companion import (
    CompanionUser, WalkRecord, CharacterConfig, SceneConfig,
    UnlockRecord, CompanionNotification
)


class CompanionDAO:
    """虚拟共走伙伴数据访问对象"""
    
    def __init__(self, db_path: str = "health_assistant.db"):
        self.db_path = db_path
    
    def get_connection(self) -> sqlite3.Connection:
        """获取数据库连接"""
        conn = sqlite3.connect(self.db_path)
        conn.row_factory = sqlite3.Row
        return conn
    
    # ==================== 用户状态操作 ====================
    
    def get_or_create_user(self, user_id: str) -> CompanionUser:
        """获取或创建用户"""
        conn = self.get_connection()
        c = conn.cursor()
        
        c.execute('SELECT * FROM companion_users WHERE user_id = ?', (user_id,))
        row = c.fetchone()
        
        if row:
            conn.close()
            return CompanionUser(
                user_id=row['user_id'],
                current_character=row['current_character'],
                current_scene=row['current_scene'],
                total_steps=row['total_steps'],
                daily_goal=row['daily_goal'],
                consecutive_days=row['consecutive_days'],
                last_record_date=row['last_record_date'],
                created_at=datetime.fromisoformat(row['created_at']) if row['created_at'] else datetime.now(),
                updated_at=datetime.fromisoformat(row['updated_at']) if row['updated_at'] else datetime.now()
            )
        
        c.execute('''
            INSERT INTO companion_users (user_id, current_character, current_scene, total_steps, daily_goal)
            VALUES (?, 'duck', 'living-room', 0, 3000)
        ''', (user_id,))
        conn.commit()
        conn.close()
        
        return CompanionUser(user_id=user_id)
    
    def update_user_steps(self, user_id: str, steps: int) -> Tuple[int, int]:
        """更新用户步数，返回(今日步数, 累计步数)"""
        conn = self.get_connection()
        c = conn.cursor()
        
        today = datetime.now().strftime('%Y-%m-%d')
        
        c.execute('SELECT total_steps FROM companion_users WHERE user_id = ?', (user_id,))
        row = c.fetchone()
        current_total = row['total_steps'] if row else 0
        
        c.execute('''
            INSERT INTO walk_records (user_id, record_date, steps, goal, achieved)
            VALUES (?, ?, ?, 
                (SELECT daily_goal FROM companion_users WHERE user_id = ?),
                CASE WHEN ? >= (SELECT daily_goal FROM companion_users WHERE user_id = ?) THEN 1 ELSE 0 END
            )
            ON CONFLICT(user_id, record_date) DO UPDATE SET
                steps = ?,
                achieved = CASE WHEN ? >= (SELECT daily_goal FROM companion_users WHERE user_id = ?) THEN 1 ELSE 0 END,
                updated_at = CURRENT_TIMESTAMP
        ''', (user_id, today, steps, user_id, steps, user_id, steps, steps, user_id))
        
        c.execute('''
            UPDATE companion_users 
            SET total_steps = ? + (SELECT steps FROM walk_records WHERE user_id = ? AND record_date = ?),
                last_record_date = ?,
                updated_at = CURRENT_TIMESTAMP
            WHERE user_id = ?
        ''', (current_total - (row['total_steps'] - current_total) if row else 0, user_id, today, today, user_id))
        
        c.execute('SELECT total_steps FROM companion_users WHERE user_id = ?', (user_id,))
        new_total = c.fetchone()['total_steps']
        
        c.execute('SELECT steps FROM walk_records WHERE user_id = ? AND record_date = ?', (user_id, today))
        today_steps = c.fetchone()['steps']
        
        conn.commit()
        conn.close()
        
        return today_steps, new_total
    
    def set_user_character(self, user_id: str, character_id: str) -> bool:
        """设置用户当前角色"""
        conn = self.get_connection()
        c = conn.cursor()
        
        c.execute('''
            UPDATE companion_users 
            SET current_character = ?, updated_at = CURRENT_TIMESTAMP
            WHERE user_id = ?
        ''', (character_id, user_id))
        
        success = c.rowcount > 0
        conn.commit()
        conn.close()
        return success
    
    def set_user_scene(self, user_id: str, scene_id: str) -> bool:
        """设置用户当前场景"""
        conn = self.get_connection()
        c = conn.cursor()
        
        c.execute('''
            UPDATE companion_users 
            SET current_scene = ?, updated_at = CURRENT_TIMESTAMP
            WHERE user_id = ?
        ''', (scene_id, user_id))
        
        success = c.rowcount > 0
        conn.commit()
        conn.close()
        return success
    
    def set_daily_goal(self, user_id: str, goal: int) -> bool:
        """设置每日目标"""
        conn = self.get_connection()
        c = conn.cursor()
        
        c.execute('''
            UPDATE companion_users 
            SET daily_goal = ?, updated_at = CURRENT_TIMESTAMP
            WHERE user_id = ?
        ''', (goal, user_id))
        
        success = c.rowcount > 0
        conn.commit()
        conn.close()
        return success
    
    def get_today_record(self, user_id: str) -> Optional[WalkRecord]:
        """获取今日记录"""
        conn = self.get_connection()
        c = conn.cursor()
        
        today = datetime.now().strftime('%Y-%m-%d')
        c.execute('''
            SELECT * FROM walk_records 
            WHERE user_id = ? AND record_date = ?
        ''', (user_id, today))
        
        row = c.fetchone()
        conn.close()
        
        if not row:
            return None
        
        return WalkRecord(
            id=row['id'],
            user_id=row['user_id'],
            record_date=row['record_date'],
            steps=row['steps'],
            duration=row['duration'],
            character_used=row['character_used'],
            scene_used=row['scene_used'],
            goal=row['goal'],
            achieved=bool(row['achieved']),
            synced=bool(row['synced'])
        )
    
    # ==================== 配置操作 ====================
    
    def get_all_characters(self) -> List[CharacterConfig]:
        """获取所有角色配置"""
        conn = self.get_connection()
        c = conn.cursor()
        
        c.execute('SELECT * FROM character_configs WHERE is_active = 1 ORDER BY unlock_steps')
        rows = c.fetchall()
        conn.close()
        
        return [
            CharacterConfig(
                character_id=row['character_id'],
                name=row['name'],
                emoji=row['emoji'],
                unlock_steps=row['unlock_steps'],
                effect=row['effect'],
                description=row['description']
            )
            for row in rows
        ]
    
    def get_all_scenes(self) -> List[SceneConfig]:
        """获取所有场景配置"""
        conn = self.get_connection()
        c = conn.cursor()
        
        c.execute('SELECT * FROM scene_configs WHERE is_active = 1 ORDER BY unlock_steps')
        rows = c.fetchall()
        conn.close()
        
        return [
            SceneConfig(
                scene_id=row['scene_id'],
                name=row['name'],
                css_class=row['css_class'],
                unlock_steps=row['unlock_steps'],
                description=row['description']
            )
            for row in rows
        ]
    
    # ==================== 解锁操作 ====================
    
    def get_unlocked_characters(self, user_id: str) -> List[str]:
        """获取用户已解锁的角色"""
        conn = self.get_connection()
        c = conn.cursor()
        
        c.execute('''
            SELECT item_id FROM unlock_records 
            WHERE user_id = ? AND unlock_type = 'character'
        ''', (user_id,))
        
        rows = c.fetchall()
        conn.close()
        
        unlocked = [row['item_id'] for row in rows]
        if 'duck' not in unlocked:
            unlocked.insert(0, 'duck')
        
        return unlocked
    
    def get_unlocked_scenes(self, user_id: str) -> List[str]:
        """获取用户已解锁的场景"""
        conn = self.get_connection()
        c = conn.cursor()
        
        c.execute('''
            SELECT item_id FROM unlock_records 
            WHERE user_id = ? AND unlock_type = 'scene'
        ''', (user_id,))
        
        rows = c.fetchall()
        conn.close()
        
        unlocked = [row['item_id'] for row in rows]
        if 'living-room' not in unlocked:
            unlocked.insert(0, 'living-room')
        
        return unlocked
    
    def create_unlock_record(self, user_id: str, unlock_type: str, item_id: str, total_steps: int) -> int:
        """创建解锁记录"""
        conn = self.get_connection()
        c = conn.cursor()
        
        c.execute('''
            INSERT INTO unlock_records (user_id, unlock_type, item_id, total_steps)
            VALUES (?, ?, ?, ?)
        ''', (user_id, unlock_type, item_id, total_steps))
        
        record_id = c.lastrowid
        conn.commit()
        conn.close()
        
        return record_id
    
    def check_and_create_unlocks(self, user_id: str, total_steps: int) -> List[str]:
        """检查并创建新的解锁项"""
        new_unlocks = []
        conn = self.get_connection()
        c = conn.cursor()
        
        characters = self.get_all_characters()
        for char in characters:
            if total_steps >= char.unlock_steps:
                c.execute('''
                    SELECT id FROM unlock_records 
                    WHERE user_id = ? AND unlock_type = 'character' AND item_id = ?
                ''', (user_id, char.character_id))
                
                if not c.fetchone():
                    self.create_unlock_record(user_id, 'character', char.character_id, total_steps)
                    new_unlocks.append(char.name)
        
        scenes = self.get_all_scenes()
        for scene in scenes:
            if total_steps >= scene.unlock_steps:
                c.execute('''
                    SELECT id FROM unlock_records 
                    WHERE user_id = ? AND unlock_type = 'scene' AND item_id = ?
                ''', (user_id, scene.scene_id))
                
                if not c.fetchone():
                    self.create_unlock_record(user_id, 'scene', scene.scene_id, total_steps)
                    new_unlocks.append(scene.name)
        
        conn.close()
        return new_unlocks
    
    # ==================== 通知操作 ====================
    
    def create_notification(self, elder_id: str, child_id: str, 
                          notification_type: str, item_name: str, message: str) -> int:
        """创建通知"""
        conn = self.get_connection()
        c = conn.cursor()
        
        c.execute('''
            INSERT INTO companion_notifications 
            (elder_id, child_id, notification_type, item_name, message)
            VALUES (?, ?, ?, ?, ?)
        ''', (elder_id, child_id, notification_type, item_name, message))
        
        notification_id = c.lastrowid
        conn.commit()
        conn.close()
        
        return notification_id
    
    def get_notifications(self, child_id: str, limit: int = 10, 
                         offset: int = 0) -> Tuple[int, List[Dict[str, Any]]]:
        """获取通知列表"""
        conn = self.get_connection()
        c = conn.cursor()
        
        c.execute('''
            SELECT COUNT(*) as total FROM companion_notifications 
            WHERE child_id = ?
        ''', (child_id,))
        total = c.fetchone()['total']
        
        c.execute('''
            SELECT n.*, u.name as elder_name
            FROM companion_notifications n
            LEFT JOIN users u ON n.elder_id = u.user_id
            WHERE n.child_id = ?
            ORDER BY n.created_at DESC
            LIMIT ? OFFSET ?
        ''', (child_id, limit, offset))
        
        rows = c.fetchall()
        conn.close()
        
        notifications = [
            {
                "id": row['id'],
                "elder_id": row['elder_id'],
                "elder_name": row.get('elder_name', ''),
                "child_id": row['child_id'],
                "notification_type": row['notification_type'],
                "item_name": row['item_name'],
                "message": row['message'],
                "read": bool(row['read']),
                "created_at": row['created_at']
            }
            for row in rows
        ]
        
        return total, notifications
    
    def mark_notification_read(self, notification_id: int) -> bool:
        """标记通知已读"""
        conn = self.get_connection()
        c = conn.cursor()
        
        c.execute('''
            UPDATE companion_notifications 
            SET read = 1
            WHERE id = ?
        ''', (notification_id,))
        
        success = c.rowcount > 0
        conn.commit()
        conn.close()
        return success
    
    # ==================== 周统计操作 ====================
    
    def get_weekly_stats(self, user_id: str) -> Dict[str, Any]:
        """获取周统计数据"""
        conn = self.get_connection()
        c = conn.cursor()
        
        today = datetime.now()
        week_start = today - timedelta(days=today.weekday())
        week_end = week_start + timedelta(days=6)
        
        week_start_str = week_start.strftime('%Y-%m-%d')
        week_end_str = week_end.strftime('%Y-%m-%d')
        
        c.execute('''
            SELECT daily_goal FROM companion_users WHERE user_id = ?
        ''', (user_id,))
        row = c.fetchone()
        daily_goal = row['daily_goal'] if row else 3000
        
        c.execute('''
            SELECT * FROM walk_records 
            WHERE user_id = ? AND record_date BETWEEN ? AND ?
            ORDER BY record_date
        ''', (user_id, week_start_str, week_end_str))
        
        records = {}
        for row in c.fetchall():
            records[row['record_date']] = row
        
        day_names = ['周一', '周二', '周三', '周四', '周五', '周六', '周日']
        daily_records = []
        total_steps = 0
        achieved_days = 0
        
        for i in range(7):
            date = week_start + timedelta(days=i)
            date_str = date.strftime('%Y-%m-%d')
            record = records.get(date_str)
            
            if record:
                steps = record['steps']
                achieved = bool(record['achieved'])
            else:
                steps = 0
                achieved = False
            
            daily_records.append({
                "date": date_str,
                "day": day_names[i],
                "steps": steps,
                "achieved": achieved
            })
            
            total_steps += steps
            if achieved:
                achieved_days += 1
        
        avg_steps = total_steps // 7 if achieved_days > 0 else 0
        
        conn.close()
        
        return {
            "week_start": week_start_str,
            "week_end": week_end_str,
            "daily_goal": daily_goal,
            "daily_records": daily_records,
            "total_steps": total_steps,
            "avg_steps": avg_steps,
            "achieved_days": achieved_days,
            "total_days": 7
        }
    
    # ==================== 鼓励消息操作 ====================
    
    def add_encouragement(self, user_id: str, message: str) -> bool:
        """添加鼓励消息"""
        conn = self.get_connection()
        c = conn.cursor()
        
        c.execute('''
            INSERT INTO companion_encouragements (user_id, message)
            VALUES (?, ?)
        ''', (user_id, message))
        
        conn.commit()
        conn.close()
        return True
    
    def get_encouragements(self, user_id: str) -> List[Dict[str, Any]]:
        """获取未读鼓励消息"""
        conn = self.get_connection()
        c = conn.cursor()
        
        c.execute('''
            SELECT id, message, created_at
            FROM companion_encouragements
            WHERE user_id = ? AND is_read = 0
            ORDER BY created_at DESC
        ''', (user_id,))
        
        rows = c.fetchall()
        
        ids = [row['id'] for row in rows]
        if ids:
            c.execute(f'''
                UPDATE companion_encouragements SET is_read = 1 
                WHERE id IN ({','.join('?' * len(ids))})
            ''', ids)
            conn.commit()
        
        conn.close()
        
        return [
            {
                "id": row['id'],
                "message": row['message'],
                "created_at": row['created_at']
            }
            for row in rows
        ]
    
    def get_unlocked_characters_detail(self, user_id: str) -> List[Dict[str, Any]]:
        """获取已解锁角色详情"""
        conn = self.get_connection()
        c = conn.cursor()
        
        c.execute('''
            SELECT ur.item_id as character_id, ur.total_steps as unlock_steps, ur.created_at as unlocked_at
            FROM unlock_records ur
            WHERE ur.user_id = ? AND ur.unlock_type = 'character'
            ORDER BY ur.created_at DESC
        ''', (user_id,))
        
        rows = c.fetchall()
        conn.close()
        
        return [
            {
                "character_id": row['character_id'],
                "unlock_steps": row['unlock_steps'],
                "unlocked_at": row['unlocked_at']
            }
            for row in rows
        ]
    
    def add_unlock_record(self, user_id: str, character_id: str, unlock_steps: int) -> bool:
        """添加解锁记录"""
        conn = self.get_connection()
        c = conn.cursor()
        
        c.execute('''
            INSERT OR IGNORE INTO unlock_records (user_id, unlock_type, item_id, total_steps)
            VALUES (?, 'character', ?, ?)
        ''', (user_id, character_id, unlock_steps))
        
        conn.commit()
        conn.close()
        return True
