#!/usr/bin/env python3
"""
生成模拟测试数据脚本
用于生成步态、语音和游戏数据，以便在演示时展示系统功能
"""

import json
import random
from datetime import datetime, timedelta

# 生成步态数据
def generate_gait_data(elder_id, days=7):
    gait_data = []
    base_date = datetime.now()
    
    for i in range(days):
        date = base_date - timedelta(days=i)
        # 生成正常或异常的步态数据
        is_abnormal = random.random() < 0.3  # 30%的概率异常
        
        if is_abnormal:
            # 异常数据
            step_length = random.uniform(0.4, 0.6)  # 步长偏短
            step_frequency = random.uniform(0.8, 1.2)  # 步频异常
            symmetry = random.uniform(0.7, 0.85)  # 对称性差
            arm_swing = random.uniform(0.1, 0.3)  # 摆臂幅度小
            body_tilt = random.uniform(5, 15)  # 身体倾斜度大
        else:
            # 正常数据
            step_length = random.uniform(0.6, 0.8)  # 正常步长
            step_frequency = random.uniform(1.2, 1.6)  # 正常步频
            symmetry = random.uniform(0.85, 1.0)  # 对称性好
            arm_swing = random.uniform(0.3, 0.5)  # 正常摆臂幅度
            body_tilt = random.uniform(0, 5)  # 身体倾斜度小
        
        data = {
            "elder_id": elder_id,
            "timestamp": date.isoformat(),
            "step_length": step_length,
            "step_frequency": step_frequency,
            "symmetry": symmetry,
            "arm_swing": arm_swing,
            "body_tilt": body_tilt,
            "is_abnormal": is_abnormal,
            "risk_level": "high" if is_abnormal else "low"
        }
        gait_data.append(data)
    
    return gait_data

# 生成语音数据
def generate_voice_data(elder_id, days=7):
    voice_data = []
    base_date = datetime.now()
    
    for i in range(days):
        date = base_date - timedelta(days=i)
        # 生成正常或异常的语音数据
        is_abnormal = random.random() < 0.2  # 20%的概率异常
        
        if is_abnormal:
            # 异常数据
            logic_score = random.randint(40, 60)  # 逻辑得分低
            emotion = random.choice(["消极", "平静"])
            hesitation_words = random.sample(["嗯", "啊", "那个", "这个", "然后"], 2)
            repetition_words = random.sample(["我", "你", "他", "然后", "但是"], 1)
            average_sentence_length = random.uniform(3, 5)  # 平均句长短
            filler_word_ratio = random.uniform(0.15, 0.3)  # 填充词比例高
        else:
            # 正常数据
            logic_score = random.randint(70, 95)  # 逻辑得分高
            emotion = random.choice(["积极", "平静"])
            hesitation_words = random.sample(["嗯", "啊", "那个"], random.randint(0, 1))
            repetition_words = []
            average_sentence_length = random.uniform(5, 8)  # 平均句长正常
            filler_word_ratio = random.uniform(0, 0.1)  # 填充词比例低
        
        data = {
            "elder_id": elder_id,
            "timestamp": date.isoformat(),
            "text": "我今天吃了药，然后去公园散步了。" if not is_abnormal else "我今天...嗯...吃了药，然后...那个...去公园散步了。",
            "logic_score": logic_score,
            "emotion": emotion,
            "hesitation_words": hesitation_words,
            "repetition_words": repetition_words,
            "average_sentence_length": average_sentence_length,
            "filler_word_ratio": filler_word_ratio,
            "is_abnormal": is_abnormal
        }
        voice_data.append(data)
    
    return voice_data

# 生成游戏数据
def generate_game_data(elder_id, days=7):
    game_data = []
    base_date = datetime.now()
    
    for i in range(days):
        date = base_date - timedelta(days=i)
        
        # 记忆配对游戏数据
        memory_game = {
            "game_type": "memory",
            "timestamp": date.isoformat(),
            "total_time_ms": random.randint(30000, 60000),  # 30-60秒
            "wrong_attempts": random.randint(0, 5),
            "pairs_matched": 6,
            "score": random.randint(60, 95)
        }
        
        # 反应测试游戏数据
        reaction_times = [random.randint(300, 800) for _ in range(5)]
        reaction_game = {
            "game_type": "reaction",
            "timestamp": (date + timedelta(hours=1)).isoformat(),
            "reaction_times_ms": reaction_times,
            "avg_reaction_time_ms": sum(reaction_times) // len(reaction_times),
            "premature_count": random.randint(0, 2),
            "valid_attempts": 5,
            "score": random.randint(50, 90)
        }
        
        game_data.extend([memory_game, reaction_game])
    
    return game_data

# 生成预警数据
def generate_alert_data(elder_id, days=7):
    alert_data = []
    base_date = datetime.now()
    
    for i in range(days):
        date = base_date - timedelta(days=i)
        # 30%的概率生成预警
        if random.random() < 0.3:
            alert = {
                "elder_id": elder_id,
                "timestamp": date.isoformat(),
                "risk_level": random.choice(["medium", "high"]),
                "message": "老人步态异常连续3天，建议关注",
                "details": {
                    "step_length": "连续3天下降15%",
                    "symmetry": "左右腿摆幅差异增大"
                },
                "suggestions": ["建议带老人去医院检查", "增加日常活动量"]
            }
            alert_data.append(alert)
    
    return alert_data

# 生成健康报告数据
def generate_health_report(elder_id):
    report = {
        "elder_id": elder_id,
        "report_date": datetime.now().isoformat(),
        "overall_status": random.choice(["正常", "轻度异常", "中度异常"]),
        "gait_analysis": {
            "status": random.choice(["正常", "异常"]),
            "details": "步长正常，步频稳定，对称性良好"
        },
        "voice_analysis": {
            "status": random.choice(["正常", "异常"]),
            "details": "逻辑连贯，情感稳定"
        },
        "game_analysis": {
            "memory_score": random.randint(60, 95),
            "reaction_score": random.randint(50, 90),
            "status": random.choice(["正常", "异常"])
        },
        "suggestions": [
            "保持日常锻炼",
            "定期进行认知训练",
            "保持良好的作息习惯"
        ]
    }
    return report

if __name__ == "__main__":
    # 生成测试数据
    elder_id = "elder001"
    
    gait_data = generate_gait_data(elder_id)
    voice_data = generate_voice_data(elder_id)
    game_data = generate_game_data(elder_id)
    alert_data = generate_alert_data(elder_id)
    health_report = generate_health_report(elder_id)
    
    # 保存数据到文件
    with open(f"test_data_{elder_id}.json", "w", encoding="utf-8") as f:
        json.dump({
            "gait_data": gait_data,
            "voice_data": voice_data,
            "game_data": game_data,
            "alert_data": alert_data,
            "health_report": health_report
        }, f, ensure_ascii=False, indent=2)
    
    print(f"测试数据已生成并保存到 test_data_{elder_id}.json")
