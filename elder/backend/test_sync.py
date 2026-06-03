import urllib.request
import json

# 同步步数数据
data = {
    "user_id": "elder_001",
    "today_steps": 3000,
    "total_steps": 8000,
    "current_character": "duck",
    "current_scene": "living-room"
}

req = urllib.request.Request(
    'http://localhost:8000/api/companion/sync',
    data=json.dumps(data).encode('utf-8'),
    headers={'Content-Type': 'application/json'},
    method='POST'
)

try:
    response = urllib.request.urlopen(req)
    print("✅ 同步成功!")
    print(response.read().decode())
except Exception as e:
    print(f"❌ 同步失败: {e}")