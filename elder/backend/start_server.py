"""
服务启动脚本
解决 app.py 和 app/ 目录的命名冲突问题
"""
import sys
import os

# 将当前目录添加到路径
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

# 确保使用正确的 Python 环境
print(f"Python 路径: {sys.executable}")
print(f"工作目录: {os.getcwd()}")

# 直接读取并执行 app.py 内容，避免模块导入冲突
with open('app.py', 'r', encoding='utf-8') as f:
    code = f.read()

# 创建独立的命名空间
namespace = {}
exec(code, namespace)

# 获取 app 对象
app = namespace.get('app')

if app:
    # 使用 uvicorn 启动，明确指定使用 websockets
    import uvicorn
    print("🚀 启动健康助手智能服务...")
    print("📡 WebSocket 端点已注册")
    uvicorn.run(
        app, 
        host='0.0.0.0', 
        port=8000, 
        log_level='info',
        ws='websockets'  # 明确指定使用 websockets 库
    )
else:
    print("❌ 错误: app 对象未找到")
    sys.exit(1)