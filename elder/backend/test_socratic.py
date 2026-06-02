#!/usr/bin/env python3
"""苏格拉底健康问诊官 - 快速测试脚本"""
import requests
import json
import time

BASE_URL = "http://localhost:8000"

def print_response(title, response):
    print(f"\n{'='*60}")
    print(f"[ {title} ]")
    print(f"{'='*60}")
    print(f"Status: {response.status_code}")
    if response.ok:
        try:
            print(json.dumps(response.json(), ensure_ascii=False, indent=2))
        except:
            print(response.text)
    else:
        print(f"Error: {response.text}")
    print()

def main():
    print("[START] 苏格拉底健康问诊官 - 快速测试\n")
    
    # 测试1：健康检查
    print("[1] 健康检查...")
    response = requests.get(f"{BASE_URL}/api/health")
    print_response("健康检查", response)
    
    # 测试2：创建用户上下文
    print("[2] 创建用户上下文...")
    user_context = {
        "user_id": "test001",
        "user_name": "测试老人",
        "diseases": ["高血压", "糖尿病"],
        "medications": ["降压药", "二甲双胍"],
        "age": 75,
        "gender": "男"
    }
    response = requests.post(
        f"{BASE_URL}/api/socratic/user-context",
        json=user_context
    )
    print_response("创建用户上下文", response)
    
    # 测试3：开始症状追问
    print("[3] 开始症状追问...")
    start_data = {
        "user_id": "test001",
        "original_question": "我最近有点头晕",
        "mode": "symptom_followup"
    }
    response = requests.post(
        f"{BASE_URL}/api/socratic/start",
        json=start_data
    )
    print_response("开始问诊", response)
    
    if not response.ok:
        print("[ERROR] 开始问诊失败，停止测试")
        return
    
    result = response.json()
    session_id = result.get("session_id")
    first_question = result.get("first_question", "无问题")
    
    print(f"[NOTE] 会话ID: {session_id}")
    print(f"[AI] AI 问: {first_question}\n")
    
    # 测试4：回答第一个问题
    print("[4] 回答第一个问题...")
    answer_data = {
        "session_id": session_id,
        "answer": "天旋地转的感觉",
        "thinking_time": 3.5
    }
    response = requests.post(
        f"{BASE_URL}/api/socratic/answer",
        json=answer_data
    )
    print_response("回答问题", response)
    
    # 测试5：查看会话详情
    print("[5] 查看会话详情...")
    response = requests.get(f"{BASE_URL}/api/socratic/session/{session_id}")
    print_response("会话详情", response)
    
    # 测试6：查看用户历史
    print("[6] 查看用户历史...")
    response = requests.get(f"{BASE_URL}/api/socratic/user/test001/sessions")
    print_response("用户会话历史", response)
    
    print("\n" + "="*60)
    print("[DONE] 测试完成！")
    print("="*60)
    print("\n[INFO] 现在你可以：")
    print("   1. 打开 http://localhost:8000/docs 继续测试")
    print("   2. 多次回答直到会话完成")
    print("   3. 查看生成的摘要和风险标记")

if __name__ == "__main__":
    try:
        main()
    except requests.exceptions.ConnectionError:
        print("\n[ERROR] 无法连接到后端服务！")
        print("   请确认后端是否正在运行：python app.py")
    except Exception as e:
        print(f"\n[ERROR] 发生错误: {e}")
        import traceback
        traceback.print_exc()
