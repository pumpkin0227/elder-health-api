"""
调试MedlinePlus响应
"""
import requests

url = "https://wsearch.nlm.nih.gov/ws/query"
params = {
    "db": "healthTopics",
    "term": "hypertension",
    "retmax": 1,
    "rettype": "topic"
}

response = requests.get(url, params=params, timeout=10)

# 保存响应
with open('medlineplus_response.xml', 'w', encoding='utf-8') as f:
    f.write(response.text)

print(f"Response saved. Status: {response.status_code}")
print(f"Content length: {len(response.text)}")

# 显示前1000字符
print("\nFirst 1000 characters:")
print(response.text[:1000])
