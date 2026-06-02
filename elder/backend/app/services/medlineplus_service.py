"""
MedlinePlus 医疗知识库服务
提供权威的英文健康信息搜索
官方网站：https://medlineplus.gov/
API文档：https://www.nlm.nih.gov/medlineplus/medlineplus_web_service.html
"""

import requests
import xml.etree.ElementTree as ET
import time
from typing import Optional, Dict, List
from functools import lru_cache
import hashlib


class MedlinePlusService:
    """MedlinePlus 医疗知识库服务"""
    
    def __init__(self):
        self.search_url = "https://wsearch.nlm.nih.gov/ws/query"
        self.connect_url = "https://connect.medlineplus.gov/application"
        self.rate_limit_delay = 0.8  # 85次/分钟限制，约0.7秒/请求，这里留点余量
        self.last_request_time = 0
        self._cache = {}  # 简单内存缓存
    
    def _rate_limit(self):
        """限速控制，避免超过85次/分钟"""
        current_time = time.time()
        time_since_last = current_time - self.last_request_time
        if time_since_last < self.rate_limit_delay:
            time.sleep(self.rate_limit_delay - time_since_last)
        self.last_request_time = time.time()
    
    def _get_cache_key(self, keyword: str) -> str:
        """生成缓存键"""
        return hashlib.md5(keyword.lower().encode()).hexdigest()
    
    def _parse_xml_response(self, xml_content: str) -> Optional[Dict]:
        """
        解析 MedlinePlus 返回的 XML
        提取标题、摘要、完整链接等信息
        """
        try:
            # 使用正则表达式直接提取关键信息
            import re
            
            results = []
            
            # 方法1：提取document块（NLM自定义格式）
            doc_pattern = r'<document[^>]*url="([^"]+)"[^>]*>(.*?)</document>'
            docs = re.findall(doc_pattern, xml_content, re.DOTALL)
            
            if docs:
                for url, content in docs[:3]:
                    # 提取title
                    title_match = re.search(r'name="title"[^>]*>([^<]+)', content)
                    title = title_match.group(1).strip() if title_match else ''
                    
                    # 清理HTML标签
                    title = self._clean_html(title)
                    
                    # 提取摘要（如果有的话）
                    summary = f"查看详情: https://medlineplus.gov/"
                    
                    if title:
                        results.append({
                            'title': title,
                            'summary': summary,
                            'url': url
                        })
            
            # 方法2：如果方法1失败，尝试直接提取link
            if not results:
                link_pattern = r'url="(https://medlineplus\.gov/[^"]+)"'
                links = re.findall(link_pattern, xml_content)
                
                for url in links[:3]:
                    # 从URL提取标题
                    title = url.replace('https://medlineplus.gov/', '').replace('.html', '').replace('-', ' ').title()
                    
                    results.append({
                        'title': title,
                        'summary': '查看详情：' + url,
                        'url': url
                    })
            
            if not results:
                print("[DEBUG] No results found")
                return None
            
            return {
                'results': results,
                'source': 'MedlinePlus (U.S. National Library of Medicine)',
                'total': len(results)
            }
            
        except Exception as e:
            print(f"[ERROR] XML 解析失败: {e}")
            return None
    
    def _clean_html(self, html_text: str) -> str:
        """清理HTML标签"""
        import re
        # 移除HTML标签
        clean = re.sub(r'<[^>]+>', '', html_text)
        # 替换HTML实体
        clean = clean.replace('&lt;', '<').replace('&gt;', '>').replace('&amp;', '&')
        clean = clean.replace('&quot;', '"').replace('&#39;', "'").replace('&nbsp;', ' ')
        # 清理多余空白
        clean = re.sub(r'\s+', ' ', clean).strip()
        return clean
    
    def search_health_topic(self, keyword: str, language: str = "en", use_cache: bool = True) -> Optional[Dict]:
        """
        根据症状/疾病关键词搜索 MedlinePlus
        
        Args:
            keyword: 搜索关键词（英文效果最佳）
            language: 语言，"en" 或 "es"
            use_cache: 是否使用缓存
        
        Returns:
            包含标题、摘要、链接的字典，或 None
        """
        if not keyword or not keyword.strip():
            return None
        
        keyword = keyword.strip()
        cache_key = self._get_cache_key(keyword)
        
        # 检查缓存
        if use_cache and cache_key in self._cache:
            cached = self._cache[cache_key]
            # 缓存1小时
            if time.time() - cached['timestamp'] < 3600:
                return cached['data']
        
        try:
            self._rate_limit()  # 限速
            
            db = "healthTopics" if language == "en" else "healthTopicsSpanish"
            params = {
                "db": db,
                "term": keyword,
                "retmax": 3,  # 返回前3条
                "rettype": "topic"
            }
            
            response = requests.get(
                self.search_url, 
                params=params, 
                timeout=15,
                headers={
                    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
                }
            )
            
            if response.status_code == 200:
                result = self._parse_xml_response(response.text)
                
                if result:
                    # 存入缓存
                    self._cache[cache_key] = {
                        'data': result,
                        'timestamp': time.time()
                    }
                
                return result
            
            return None
            
        except requests.exceptions.Timeout:
            print(f"MedlinePlus 请求超时: {keyword}")
            return None
        except requests.exceptions.RequestException as e:
            print(f"MedlinePlus 请求失败: {e}")
            return None
    
    def get_health_info(self, symptom: str) -> str:
        """
        获取健康信息，返回格式化的文本
        用于直接回复用户
        """
        result = self.search_health_topic(symptom)
        
        if not result or not result.get('results'):
            return None
        
        disclaimer = "\n\n⚠️ **重要提醒**：以上信息仅供参考，不能替代专业医疗建议。如有疑问，请咨询医生。"
        
        response_parts = []
        response_parts.append(f"📚 **关于「{symptom}」的健康信息**\n")
        response_parts.append(f"来源：{result['source']}\n")
        
        for i, item in enumerate(result['results'][:2], 1):  # 最多2条
            response_parts.append(f"\n**{i}. {item['title']}**")
            response_parts.append(f"\n{item['summary']}")
            if item['url']:
                response_parts.append(f"\n🔗 详情：{item['url']}")
        
        response_parts.append(disclaimer)
        
        return ''.join(response_parts)
    
    def translate_and_search(self, chinese_keyword: str) -> Optional[Dict]:
        """
        中文关键词翻译后搜索
        常用健康词汇的中英对照
        """
        translations = {
            '高血压': 'high blood pressure',
            '糖尿病': 'diabetes',
            '感冒': 'common cold',
            '头痛': 'headache',
            '背痛': 'back pain',
            '失眠': 'insomnia',
            '抑郁': 'depression',
            '焦虑': 'anxiety',
            '心脏病': 'heart disease',
            '哮喘': 'asthma',
            '关节炎': 'arthritis',
            '骨质疏松': 'osteoporosis',
            '肥胖': 'obesity',
            '肺癌': 'lung cancer',
            '乳腺癌': 'breast cancer',
            '老年痴呆': 'alzheimer',
            '帕金森': 'parkinson disease',
            '中风': 'stroke',
            '贫血': 'anemia',
            '胃炎': 'gastritis'
        }
        
        english_keyword = translations.get(chinese_keyword, chinese_keyword)
        return self.search_health_topic(english_keyword)


# 全局单例实例
medlineplus_service = MedlinePlusService()


# 示例用法
if __name__ == "__main__":
    service = MedlinePlusService()
    
    # 测试英文搜索
    print("测试搜索 'hypertension':")
    result = service.search_health_topic("hypertension")
    if result:
        print(f"找到 {result['total']} 条结果")
        for r in result['results']:
            print(f"\n标题: {r['title']}")
            print(f"摘要: {r['summary'][:100]}...")
    
    # 测试中文翻译搜索
    print("\n" + "="*50)
    print("测试中文搜索 '高血压':")
    result = service.translate_and_search("高血压")
    if result:
        print(f"找到 {result['total']} 条结果")
