import asyncio
import websockets

async def test():
    async with websockets.connect('ws://localhost:8001/ws/test/test_user') as ws:
        await ws.send('Hello WebSocket')
        print(await ws.recv())

asyncio.run(test())