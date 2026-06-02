"""
测试MedlinePlus服务
"""
import sys
import io

# 设置标准输出编码
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')

sys.path.insert(0, 'd:/我和美璐/elderly-people/elder')

from backend.app.services.medlineplus_service import medlineplus_service

def test_search():
    """测试搜索功能"""
    print("=" * 60)
    print("测试 MedlinePlus 医疗知识库 API")
    print("=" * 60)
    
    # 测试英文搜索
    print("\n1. 测试英文搜索 'hypertension':")
    result = medlineplus_service.search_health_topic("hypertension")
    if result:
        print(f"✅ 成功！找到 {result['total']} 条结果")
        for i, item in enumerate(result['results'], 1):
            print(f"\n  [{i}] {item['title']}")
            print(f"      摘要: {item['summary'][:100]}...")
    else:
        print("❌ 搜索失败")
    
    # 测试中文翻译搜索
    print("\n" + "=" * 60)
    print("2. 测试中文搜索 '高血压':")
    result = medlineplus_service.translate_and_search("高血压")
    if result:
        print(f"✅ 成功！找到 {result['total']} 条结果")
        for i, item in enumerate(result['results'], 1):
            print(f"\n  [{i}] {item['title']}")
            print(f"      摘要: {item['summary'][:100]}...")
    else:
        print("❌ 搜索失败")
    
    # 测试头痛
    print("\n" + "=" * 60)
    print("3. 测试搜索 'headache':")
    result = medlineplus_service.search_health_topic("headache")
    if result:
        print(f"✅ 成功！找到 {result['total']} 条结果")
        for i, item in enumerate(result['results'][:2], 1):
            print(f"\n  [{i}] {item['title']}")
            print(f"      摘要: {item['summary'][:100]}...")
    else:
        print("❌ 搜索失败")
    
    # 测试获取格式化信息
    print("\n" + "=" * 60)
    print("4. 测试获取格式化健康信息:")
    info = medlineplus_service.get_health_info("diabetes")
    if info:
        print(f"✅ 成功！")
        print(f"\n{info}")
    else:
        print("❌ 获取失败")
    
    print("\n" + "=" * 60)
    print("测试完成！")
    print("=" * 60)

if __name__ == "__main__":
    test_search()
