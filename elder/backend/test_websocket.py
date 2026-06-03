import asyncio
import websockets

async def test_websocket():
    uri = "ws://localhost:8000/ws/companion/elder/elder_001"
    try:
        async with websockets.connect(uri) as websocket:
            print("✅ WebSocket 连接成功！")
            await websocket.send("Hello from test")
            print("📤 消息已发送")
            response = await websocket.recv()
            print(f"📥 收到响应: {response}")
    except Exception as e:
        print(f"❌ 连接失败: {e}")

asyncio.run(test_websocket())