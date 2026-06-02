"""
简单测试MedlinePlus API连接
"""
import requests
import xml.etree.ElementTree as ET

def test_api():
    """直接测试API"""
    print("=" * 60)
    print("Testing MedlinePlus API")
    print("=" * 60)
    
    url = "https://wsearch.nlm.nih.gov/ws/query"
    params = {
        "db": "healthTopics",
        "term": "hypertension",
        "retmax": 2,
        "rettype": "topic"
    }
    
    try:
        print("\n1. Testing API connection...")
        response = requests.get(url, params=params, timeout=10)
        print(f"   Status: {response.status_code}")
        
        if response.status_code == 200:
            print("   Connection: OK")
            
            # 解析XML
            print("\n2. Parsing XML response...")
            root = ET.fromstring(response.text)
            
            # 查找条目
            entries = root.findall('.//{http://www.w3.org/2005/Atom}entry')
            print(f"   Found {len(entries)} entries")
            
            for i, entry in enumerate(entries[:2], 1):
                title_elem = entry.find('.//{http://www.w3.org/2005/Atom}title')
                summary_elem = entry.find('.//{http://www.w3.org/2005/Atom}summary')
                
                if title_elem is not None:
                    print(f"\n   [{i}] Title: {title_elem.text[:50]}...")
                if summary_elem is not None:
                    print(f"       Summary: {summary_elem.text[:100]}...")
            
            print("\n" + "=" * 60)
            print("All tests passed!")
            print("=" * 60)
        else:
            print("   Error: Unexpected status code")
            
    except Exception as e:
        print(f"   Error: {e}")

if __name__ == "__main__":
    test_api()
