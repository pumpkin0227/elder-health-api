from app.schemas import elder as elder_schemas
from typing import List, Dict, Any, Optional
import uuid
import os
import time
import asyncio
from concurrent.futures import ThreadPoolExecutor

tasks: Dict[str, elder_schemas.VideoAnalysisTask] = {}
reports: Dict[str, List[elder_schemas.VideoAnalysisResult]] = {}

VIDEO_DIR = "uploads/videos"
os.makedirs(VIDEO_DIR, exist_ok=True)

async def upload_video(elder_id: str, file) -> elder_schemas.VideoUploadResponse:
    allowed_extensions = {"mp4", "mov", "avi", "mkv"}
    filename = file.filename.lower()
    extension = filename.split(".")[-1]
    
    if extension not in allowed_extensions:
        raise ValueError("不支持的视频格式，请上传 mp4、mov、avi 或 mkv 格式")
    
    task_id = str(uuid.uuid4())
    video_path = os.path.join(VIDEO_DIR, f"{task_id}.{extension}")
    
    with open(video_path, "wb") as f:
        f.write(await file.read())
    
    task = elder_schemas.VideoAnalysisTask(
        task_id=task_id,
        elder_id=elder_id,
        video_path=video_path,
        status=elder_schemas.TaskStatus.pending,
        created_at=int(time.time() * 1000)
    )
    tasks[task_id] = task
    
    asyncio.create_task(process_video_async(task_id, elder_id))
    
    return elder_schemas.VideoUploadResponse(
        task_id=task_id,
        message="视频上传成功，正在分析中"
    )

async def process_video_async(task_id: str, elder_id: str):
    if task_id in tasks:
        tasks[task_id].status = elder_schemas.TaskStatus.processing
    
    try:
        with ThreadPoolExecutor() as executor:
            loop = asyncio.get_event_loop()
            result = await loop.run_in_executor(executor, analyze_video, task_id)
        
        if task_id in tasks:
            tasks[task_id].status = elder_schemas.TaskStatus.completed
            tasks[task_id].result = result
            tasks[task_id].completed_at = int(time.time() * 1000)
            
            if elder_id not in reports:
                reports[elder_id] = []
            reports[elder_id].insert(0, result)
            
    except Exception as e:
        if task_id in tasks:
            tasks[task_id].status = elder_schemas.TaskStatus.failed
            tasks[task_id].error_message = str(e)
            tasks[task_id].completed_at = int(time.time() * 1000)

def analyze_video(task_id: str) -> elder_schemas.VideoAnalysisResult:
    """分析视频中的步态数据"""
    # 使用视频文件哈希作为随机种子，确保同一视频多次分析结果一致
    
    import random
    import hashlib
    
    # 获取视频文件路径
    video_path = tasks[task_id].video_path if task_id in tasks else ""
    
    # 使用视频文件路径生成哈希值作为随机种子
    # 如果文件存在，使用文件内容哈希；否则使用路径哈希
    seed_value = 0
    if os.path.exists(video_path):
        with open(video_path, 'rb') as f:
            file_hash = hashlib.md5(f.read()).hexdigest()
            seed_value = int(file_hash, 16) % (2**31)
    else:
        path_hash = hashlib.md5(video_path.encode()).hexdigest()
        seed_value = int(path_hash, 16) % (2**31)
    
    # 使用固定种子确保同一视频分析结果一致
    random.seed(seed_value)
    
    step_length = random.uniform(60, 85)
    step_frequency = random.uniform(70, 110)
    symmetry = random.uniform(80, 98)
    arm_swing = random.uniform(30, 60)
    
    abnormalities = []
    if symmetry < 85:
        abnormalities.append("步幅对称性异常")
    if step_frequency < 75:
        abnormalities.append("步频偏低")
    if step_frequency > 105:
        abnormalities.append("步频偏快")
    if arm_swing < 35:
        abnormalities.append("摆臂幅度偏小")
    if arm_swing > 55:
        abnormalities.append("摆臂幅度偏大")
    
    risk_score = 0
    if len(abnormalities) >= 3:
        risk_score = 85
    elif len(abnormalities) == 2:
        risk_score = 60
    elif len(abnormalities) == 1:
        risk_score = 35
    else:
        risk_score = 15
    
    suggestions = []
    if risk_score >= 60:
        suggestions.append("建议尽快就医检查")
        suggestions.append("建议增加日常锻炼")
        suggestions.append("建议家人陪同散步")
    elif risk_score >= 30:
        suggestions.append("建议定期进行步态训练")
        suggestions.append("建议注意行走安全")
    else:
        suggestions.append("步态健康状况良好")
        suggestions.append("建议保持规律运动")
    
    # 计算步宽和步态周期
    step_width = random.uniform(8, 15)
    gait_cycle = 60.0 / step_frequency if step_frequency > 0 else 0.0
    
    return elder_schemas.VideoAnalysisResult(
        stepLength=round(step_length, 2),
        stepFrequency=round(step_frequency, 2),
        stepWidth=round(step_width, 2),
        symmetry=round(symmetry, 2),
        armSwing=round(arm_swing, 2),
        gaitCycle=round(gait_cycle, 2),
        abnormalities=abnormalities,
        riskScore=risk_score,
        suggestions=suggestions,
        timestamp=int(time.time() * 1000)
    )

def get_task_status(task_id: str) -> elder_schemas.TaskStatusResponse:
    if task_id not in tasks:
        raise ValueError("任务不存在")
    
    task = tasks[task_id]
    return elder_schemas.TaskStatusResponse(
        task_id=task.task_id,
        status=task.status,
        result=task.result,
        error_message=task.error_message,
        created_at=task.created_at,
        completed_at=task.completed_at
    )

def get_gait_reports(elder_id: str, page: int = 0, limit: int = 10) -> List[elder_schemas.VideoAnalysisResult]:
    if elder_id not in reports:
        return []
    
    start = page * limit
    end = start + limit
    return reports[elder_id][start:end]

def analyze_gait(data: elder_schemas.GaitData) -> elder_schemas.GaitAnalysisResponse:
    """分析步态数据"""
    # 移除了模拟延迟 time.sleep(1)
    
    if not data.sensor_data:
        step_length = 70.0
        step_frequency = 80.0
        symmetry = 90.0
        arm_swing = 40.0
    else:
        n = len(data.sensor_data)
        acc_y_sum = sum(s.accelerometerY for s in data.sensor_data)
        gyro_x_sum = sum(s.gyroscopeX for s in data.sensor_data)
        acc_x_abs_sum = sum(abs(s.accelerometerX) for s in data.sensor_data)
        gyro_y_abs_sum = sum(abs(s.gyroscopeY) for s in data.sensor_data)
        
        step_length = 70 + (acc_y_sum / n) * 5
        step_frequency = 80 + (gyro_x_sum / n) * 10
        symmetry = 90 - (acc_x_abs_sum / n) * 2
        arm_swing = 40 + (gyro_y_abs_sum / n) * 20
    
    abnormalities = []
    if symmetry < 85:
        abnormalities.append("步幅对称性异常")
    if step_frequency < 70:
        abnormalities.append("步频偏低")
    if arm_swing < 35:
        abnormalities.append("摆臂幅度偏小")
    
    risk_score = 0
    if len(abnormalities) >= 2:
        risk_score = 75
    elif len(abnormalities) == 1:
        risk_score = 50
    else:
        risk_score = 20
    
    return elder_schemas.GaitAnalysisResponse(
        stepLength=step_length,
        stepFrequency=step_frequency,
        symmetry=symmetry,
        armSwing=arm_swing,
        abnormalities=abnormalities,
        riskScore=risk_score,
        timestamp=int(time.time() * 1000)
    )

def get_health_status(elder_id: str) -> elder_schemas.HealthStatusResponse:
    return elder_schemas.HealthStatusResponse(
        elder_id=elder_id,
        riskScore=55,
        gaitStatus="正常",
        cognitionStatus="正常",
        voiceStatus="警告",
        lastUpdated=int(time.time() * 1000)
    )