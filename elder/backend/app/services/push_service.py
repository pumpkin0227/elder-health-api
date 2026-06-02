"""
苏格拉底健康问诊官 - 推送通知服务
负责将健康预警推送给子女端
支持多种推送方式：企业微信机器人、钉钉机器人、WebSocket、自定义Webhook等
"""
import httpx
import json
import os
from typing import Dict, Any, Optional, List
from datetime import datetime
from dotenv import load_dotenv

load_dotenv()


class PushService:
    """推送通知服务"""
    
    def __init__(self):
        # 推送渠道配置
        self.webhook_urls = {
            "wecom": os.getenv("ENTERPRISE_WECHAT_WEBHOOK", None),
            "dingtalk": os.getenv("DINGTALK_WEBHOOK", None),
        }
        self.custom_webhook_url = os.getenv("CUSTOM_WEBHOOK_URL", None)
        self.push_enabled = os.getenv("PUSH_ENABLED", "false").lower() == "true"
        
        # 存储推送记录
        self.push_history: List[Dict[str, Any]] = []
        
        # 风险名称映射
        self.risk_names = {
            "fall_risk": "跌倒风险",
            "cognitive_risk": "认知下降风险",
            "medication_risk": "药物副作用风险",
            "emergency": "紧急情况",
            "cognitive_decline": "认知下降风险",
            "drug_side_effect": "药物副作用风险"
        }
    
    async def send_to_child(
        self,
        user_id: str,
        title: str,
        content: str,
        extra: Optional[Dict] = None
    ) -> bool:
        """向子女端发送通知
        
        Args:
            user_id: 老人用户ID
            title: 通知标题
            content: 通知内容
            extra: 附加数据（会话ID、风险标记等）
        
        Returns:
            是否发送成功
        """
        if not self.push_enabled:
            # 未启用推送，仅记录
            self._save_notification(user_id, title, content, extra)
            return True
        
        # 1. 保存到数据库（作为消息记录）
        self._save_notification(user_id, title, content, extra)
        
        success = False
        
        # 2. 通过 WebSocket 推送（实时）
        try:
            await self._send_via_websocket(user_id, title, content, extra)
            success = True
        except Exception as e:
            print(f"WebSocket 推送失败: {e}")
        
        # 3. 通过企业微信/钉钉推送（备用）
        try:
            await self._send_via_webhook(title, content, extra)
            success = True
        except Exception as e:
            print(f"Webhook 推送失败: {e}")
        
        # 4. 通过自定义 Webhook 推送
        try:
            await self._send_via_custom_webhook(user_id, title, content, extra)
            success = True
        except Exception as e:
            print(f"自定义 Webhook 推送失败: {e}")
        
        return success
    
    def _save_notification(self, user_id: str, title: str, content: str, extra: Optional[Dict] = None):
        """保存通知到数据库/日志"""
        print(f"[NOTIFICATION] user={user_id}, title={title}, content={content}")
        if extra:
            print(f"[NOTIFICATION] extra={json.dumps(extra, ensure_ascii=False)}")
        
        # 记录到历史
        record = {
            "user_id": user_id,
            "title": title,
            "content": content,
            "extra": extra or {},
            "timestamp": datetime.now().isoformat()
        }
        self.push_history.append(record)
        
        # 保留最近100条记录
        if len(self.push_history) > 100:
            self.push_history = self.push_history[-100:]
    
    async def _send_via_websocket(self, user_id: str, title: str, content: str, extra: Optional[Dict]):
        """通过 WebSocket 实时推送"""
        try:
            from app.api.websocket import connection_manager
            message = {
                "type": "risk_alert",
                "user_id": user_id,
                "title": title,
                "content": content,
                "extra": extra,
                "timestamp": datetime.now().isoformat()
            }
            await connection_manager.send_to_child(user_id, message)
            print(f"✅ WebSocket 推送成功: {user_id}")
        except ImportError:
            pass
        except Exception as e:
            print(f"❌ WebSocket 推送失败: {e}")
    
    async def _send_via_webhook(self, title: str, content: str, extra: Optional[Dict]):
        """通过企业微信/钉钉 webhook 推送"""
        # 企业微信机器人
        if self.webhook_urls["wecom"]:
            try:
                async with httpx.AsyncClient(timeout=10.0) as client:
                    markdown_content = f"""### {title}

{content}"""
                    
                    if extra:
                        markdown_content += f"\n\n**附加信息:**\n"
                        if extra.get("session_id"):
                            markdown_content += f"- 会话ID: {extra['session_id']}\n"
                        if extra.get("risk_flags"):
                            risk_text = ", ".join([self.risk_names.get(r, r) for r in extra["risk_flags"]])
                            markdown_content += f"- 风险标记: {risk_text}\n"
                    
                    await client.post(
                        self.webhook_urls["wecom"],
                        json={
                            "msgtype": "markdown",
                            "markdown": {
                                "content": markdown_content
                            }
                        }
                    )
                print("✅ 企业微信推送成功")
            except Exception as e:
                print(f"❌ 企业微信推送失败: {e}")
        
        # 钉钉机器人
        if self.webhook_urls["dingtalk"]:
            try:
                async with httpx.AsyncClient(timeout=10.0) as client:
                    markdown_content = f"### {title}\n\n{content}"
                    
                    if extra:
                        if extra.get("risk_flags"):
                            risk_text = ", ".join([self.risk_names.get(r, r) for r in extra["risk_flags"]])
                            markdown_content += f"\n\n**风险标记:** {risk_text}"
                    
                    await client.post(
                        self.webhook_urls["dingtalk"],
                        json={
                            "msgtype": "markdown",
                            "markdown": {
                                "title": title,
                                "text": markdown_content
                            }
                        }
                    )
                print("✅ 钉钉推送成功")
            except Exception as e:
                print(f"❌ 钉钉推送失败: {e}")
    
    async def _send_via_custom_webhook(self, user_id: str, title: str, content: str, extra: Optional[Dict]):
        """通过自定义 Webhook 推送"""
        if not self.custom_webhook_url:
            return
        
        try:
            async with httpx.AsyncClient(timeout=10.0) as client:
                payload = {
                    "user_id": user_id,
                    "title": title,
                    "content": content,
                    "extra": extra or {},
                    "timestamp": datetime.now().isoformat()
                }
                await client.post(
                    self.custom_webhook_url,
                    json=payload,
                    headers={"Content-Type": "application/json"}
                )
            print("✅ 自定义 Webhook 推送成功")
        except Exception as e:
            print(f"❌ 自定义 Webhook 推送失败: {e}")
    
    async def send_screening_report(
        self,
        user_id: str,
        session_id: str,
        summary: str,
        risk_flags: list,
        recommended_action: str
    ):
        """发送筛查报告"""
        risk_text = ", ".join([self.risk_names.get(r, r) for r in risk_flags])
        
        title = "📋 健康筛查报告"
        content = f"""
筛查结果：{summary}

风险提示：{risk_text}

建议行动：{recommended_action or "请关注老人健康状况"}
"""
        
        await self.send_to_child(
            user_id=user_id,
            title=title,
            content=content.strip(),
            extra={
                "session_id": session_id,
                "risk_flags": risk_flags,
                "recommended_action": recommended_action,
                "summary": summary
            }
        )
    
    def get_push_history(self, user_id: Optional[str] = None) -> List[Dict[str, Any]]:
        """获取推送历史"""
        history = self.push_history
        if user_id:
            history = [h for h in history if h["user_id"] == user_id]
        return history


# 全局推送服务实例
push_service = PushService()
