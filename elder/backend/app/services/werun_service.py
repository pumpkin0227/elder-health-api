import json
import base64
import requests
from Crypto.Cipher import AES
from typing import Dict, Any
from fastapi import HTTPException

class WeRunService:
    """微信运动步数解密服务"""
    
    def __init__(self, appid: str, secret: str):
        self.appid = appid
        self.secret = secret
    
    def get_session_key(self, code: str) -> str:
        """通过 code 换取 session_key"""
        url = "https://api.weixin.qq.com/sns/jscode2session"
        params = {
            "appid": self.appid,
            "secret": self.secret,
            "js_code": code,
            "grant_type": "authorization_code"
        }
        
        try:
            resp = requests.get(url, params=params, timeout=10)
            data = resp.json()
            
            if "session_key" in data:
                return data["session_key"]
            else:
                raise HTTPException(
                    status_code=400, 
                    detail=f"获取session_key失败: {data.get('errmsg', '未知错误')}"
                )
        except requests.RequestException as e:
            raise HTTPException(status_code=500, detail=f"网络请求失败: {str(e)}")
    
    def decrypt_werun_data(self, encrypted_data: str, iv: str, session_key: str) -> Dict[str, Any]:
        """解密微信运动数据"""
        try:
            session_key_b64 = base64.b64decode(session_key)
            encrypted_data_b64 = base64.b64decode(encrypted_data)
            iv_b64 = base64.b64decode(iv)
            
            cipher = AES.new(session_key_b64, AES.MODE_CBC, iv_b64)
            decrypted = cipher.decrypt(encrypted_data_b64)
            
            pad_len = decrypted[-1]
            if pad_len < 1 or pad_len > 32:
                raise ValueError("Invalid padding length")
            decrypted = decrypted[:-pad_len]
            
            result = json.loads(decrypted)
            return result
            
        except Exception as e:
            raise HTTPException(status_code=400, detail=f"解密失败: {str(e)}")
    
    def get_today_steps(self, encrypted_data: str, iv: str, code: str) -> int:
        """获取今日步数（一站式接口）"""
        session_key = self.get_session_key(code)
        decrypted = self.decrypt_werun_data(encrypted_data, iv, session_key)
        
        step_info_list = decrypted.get("stepInfoList", [])
        if not step_info_list:
            return 0
        
        today_step = step_info_list[-1].get("step", 0)
        return today_step


werun_service = None

def init_werun_service(appid: str, secret: str):
    global werun_service
    werun_service = WeRunService(appid, secret)
    return werun_service