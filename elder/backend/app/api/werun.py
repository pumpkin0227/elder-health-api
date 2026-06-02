from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
from typing import Optional
import os

from app.services.werun_service import werun_service

router = APIRouter(prefix="/api/werun", tags=["微信步数"])


class WeRunDecryptRequest(BaseModel):
    """解密请求模型"""
    encrypted_data: str
    iv: str
    code: str


class WeRunDecryptResponse(BaseModel):
    """解密响应模型"""
    success: bool
    steps: Optional[int] = None
    message: Optional[str] = None
    step_info_list: Optional[list] = None


@router.post("/decrypt", response_model=WeRunDecryptResponse)
async def decrypt_werun_steps(request: WeRunDecryptRequest):
    """
    解密微信运动步数
    
    流程：
    1. 小程序调用 wx.login 获取 code
    2. 小程序调用 wx.getWeRunData 获取 encrypted_data 和 iv
    3. 小程序将 code, encrypted_data, iv 发送到此接口
    4. 后端解密后返回今日步数
    """
    if not werun_service:
        raise HTTPException(status_code=500, detail="微信服务未初始化")
    
    try:
        today_steps = werun_service.get_today_steps(
            encrypted_data=request.encrypted_data,
            iv=request.iv,
            code=request.code
        )
        
        return WeRunDecryptResponse(
            success=True,
            steps=today_steps,
            message="获取成功"
        )
        
    except HTTPException as e:
        return WeRunDecryptResponse(
            success=False,
            message=e.detail
        )
    except Exception as e:
        return WeRunDecryptResponse(
            success=False,
            message=f"服务器错误: {str(e)}"
        )


@router.get("/health")
async def health_check():
    """健康检查"""
    return {"status": "ok", "service": "werun"}


@router.post("/history")
async def get_history_steps(request: WeRunDecryptRequest):
    """获取历史步数列表"""
    if not werun_service:
        raise HTTPException(status_code=500, detail="微信服务未初始化")
    
    try:
        session_key = werun_service.get_session_key(request.code)
        decrypted = werun_service.decrypt_werun_data(
            encrypted_data=request.encrypted_data,
            iv=request.iv,
            session_key=session_key
        )
        
        step_info_list = decrypted.get("stepInfoList", [])
        
        return {
            "success": True,
            "step_info_list": step_info_list,
            "today_steps": step_info_list[-1].get("step", 0) if step_info_list else 0
        }
        
    except Exception as e:
        return {
            "success": False,
            "message": str(e)
        }