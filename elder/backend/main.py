from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
import sys
import os

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from app.api import elder, child

app = FastAPI(
    title="守望者后端服务",
    description="基于多模态AI的银发族认知衰退预警与干预系统",
    version="1.0.0"
)

# 配置CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

# 注册路由
app.include_router(elder.router, prefix="/api/elder", tags=["elder"])
app.include_router(child.router, prefix="/api/child", tags=["child"])

@app.get("/")
def read_root():
    return {"message": "守望者后端服务运行中"}

@app.get("/health")
def health_check():
    return {"status": "healthy"}
