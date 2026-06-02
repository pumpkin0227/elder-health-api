"""
调试XML结构
"""
import requests
import xml.etree.ElementTree as ET

url = "https://wsearch.nlm.nih.gov/ws/query"
params = {
    "db": "healthTopics",
    "term": "hypertension",
    "retmax": 1,
    "rettype": "topic"
}

response = requests.get(url, params=params, timeout=10)
print("Full XML Response:")
print(response.text)
print("\n" + "="*60)

# 解析
root = ET.fromstring(response.text)
print("\nRoot element:", root.tag)
print("\nAll elements in document:")
for elem in root.iter():
    print(f"  {elem.tag}: {elem.text[:50] if elem.text else 'None'}...")
