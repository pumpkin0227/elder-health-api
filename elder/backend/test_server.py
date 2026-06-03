"""
简单的测试服务器，验证 WebSocket 功能
"""
from fastapi import FastAPI, WebSocket

app = FastAPI()

@app.get("/")
def read_root():
    return {"message": "Hello World"}

@app.websocket("/ws/test/{user_id}")
async def websocket_test(websocket: WebSocket, user_id: str):
    await websocket.accept()
    print(f"用户 {user_id} 已连接")
    try:
        while True:
            data = await websocket.receive_text()
            print(f"收到消息: {data}")
            await websocket.send_text(f"收到: {data}")
    except Exception as e:
        print(f"连接异常: {e}")

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8001, ws="websockets")