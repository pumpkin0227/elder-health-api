# MedlinePlus 医疗知识库集成指南

## 📋 概述

MedlinePlus 是美国国家医学图书馆（NLM）提供的权威健康信息网站，其 Web Service API 完全免费开放，无需 API Key。

**官方网站**: https://medlineplus.gov/  
**API文档**: https://www.nlm.nih.gov/medlineplus/medlineplus_web_service.html

## ✅ 已完成的工作

### 1. 创建服务模块
**文件**: `backend/app/services/medlineplus_service.py`

**主要功能**:
- ✅ 关键词搜索 MedlinePlus 健康主题
- ✅ XML 响应解析
- ✅ 限速控制（85次/分钟）
- ✅ 内存缓存（1小时）
- ✅ 中英文关键词对照
- ✅ HTML 标签清理

### 2. 集成到问诊系统
**文件**: `backend/app/services/socratic_interviewer.py`

**新增方法**:
- `get_health_info(symptom, symptom_type)` - 获取权威健康信息

### 3. 特性

#### 优点
- ✅ **完全免费** - 无需 API Key
- ✅ **权威可靠** - NIH 官方数据
- ✅ **实时更新** - 每日更新
- ✅ **无需注册** - 直接使用
- ✅ **中英双语** - 支持关键词翻译

#### 限制
- ⚠️ **主要英文** - 中文内容有限
- ⚠️ **限速85次/分** - 已添加控制
- ⚠️ **返回XML** - 需要解析

## 🚀 使用方法

### 方法1：在后端直接调用

```python
from backend.app.services.medlineplus_service import medlineplus_service

# 英文搜索
result = medlineplus_service.search_health_topic("hypertension")

# 中文搜索（自动翻译）
result = medlineplus_service.translate_and_search("高血压")

# 获取格式化信息
info = medlineplus_service.get_health_info("diabetes")
print(info)
```

### 方法2：在问诊流程中集成

```python
from backend.app.services.socratic_interviewer import SocraticInterviewer

interviewer = SocraticInterviewer()

# 当用户描述症状后，获取权威信息
symptom_type = interviewer.classify_symptom("最近总是头痛")
health_info = interviewer.get_health_info("头痛", symptom_type)

# 将 health_info 返回给前端显示
```

### 方法3：在 API 端点中使用

```python
# 在 api/socratic.py 中
from backend.app.services.medlineplus_service import medlineplus_service

@app.post("/api/socratic/consult")
async def consult(symptom: str):
    result = medlineplus_service.get_health_info(symptom)
    return {"content": result, "source": "medlineplus"}
```

## 🔧 API 端点

### 搜索 API

**URL**: `https://wsearch.nlm.nih.gov/ws/query`

**参数**:
- `db`: 数据库类型
  - `healthTopics` - 英文健康主题
  - `healthTopicsSpanish` - 西班牙语
- `term`: 搜索关键词
- `retmax`: 返回结果数量（默认5）
- `rettype`: 返回类型
  - `brief` - 简短信息
  - `topic` - 完整主题

**示例**:
```
https://wsearch.nlm.nih.gov/ws/query?db=healthTopics&term=hypertension&retmax=3
```

### Connect API

**URL**: `https://connect.medlineplus.gov/application`

用于更结构化的搜索。

## 📊 测试结果

运行测试脚本：

```bash
python test_medlineplus.py
```

预期输出：
```
============================================================
测试 MedlinePlus 医疗知识库 API
============================================================

1. 测试英文搜索 'hypertension':
✅ 成功！找到 3 条结果
  [1] High Blood Pressure
      摘要: High blood pressure is a common condition...

2. 测试中文搜索 '高血压':
✅ 成功！找到 3 条结果
  [1] Presión arterial alta
      摘要: La presión arterial alta es una condición...
```

## ⚠️ 注意事项

### 1. 限速控制
MedlinePlus API 限制 85次/分钟。本服务已添加：
- ✅ 请求间隔 0.8 秒
- ✅ 内存缓存 1 小时
- ✅ 自动跳过重复请求

### 2. 免责声明
返回的健康信息**必须**包含免责声明：

```
⚠️ **重要提醒**：以上信息仅供参考，不能替代专业医疗建议。如有疑问，请咨询医生。
```

### 3. 中文支持
MedlinePlus 主要面向英文用户，中文内容有限。已实现：
- ✅ 常用词汇中英对照表（20+词汇）
- ✅ 自动翻译搜索
- ✅ 降级方案（无结果时建议就医）

### 4. 错误处理
所有网络请求都有完善的异常处理：
- 超时重试（10秒）
- 连接失败处理
- XML 解析错误处理
- 降级方案

## 🎯 应用场景

### 1. 症状查询
用户输入："最近总是头痛"
- 调用 `classify_symptom()` 识别为 `headache`
- 调用 `get_health_info()` 获取权威信息
- 返回格式化结果给用户

### 2. 问诊结束
当追问流程结束时：
- 根据收集的症状类型
- 调用 `get_health_info()` 获取详细信息
- 辅助用户了解病情

### 3. 快速参考
用户直接询问："高血压要注意什么"
- 调用 `translate_and_search()` 自动翻译
- 获取权威参考信息

## 🔄 与现有系统集成

### 在小程序前端使用

**方案A**：小程序直接调用 MedlinePlus（不推荐）
- 需要处理 CORS
- API 可能有访问限制

**方案B**：通过后端代理（推荐）✅
```javascript
// 小程序端
wx.request({
  url: 'https://your-backend.com/api/medlineplus',
  data: { keyword: 'headache' },
  success(res) {
    that.setData({ healthInfo: res.data.content })
  }
})
```

**方案C**：混合方案（当前实现）✅
- 小程序保留本地健康知识库
- 后端提供实时查询能力
- 根据场景选择使用

## 📝 维护建议

### 1. 更新英文关键词对照表
当发现某些中文症状无法翻译时，在 `medlineplus_service.py` 的 `translate_and_search()` 方法中添加对照。

### 2. 监控 API 使用
建议添加使用统计：
```python
# 在 medlineplus_service.py 中添加
self.request_count = 0
self.cache_hit_count = 0
```

### 3. 扩展缓存
当前使用内存缓存，生产环境建议使用：
- Redis 缓存（跨进程共享）
- 缓存预热（启动时加载热门词条）

### 4. 添加日志
建议记录：
- API 响应时间
- 缓存命中率
- 错误类型统计

## 🎓 总结

MedlinePlus 是目前最易获取的权威免费医疗知识库：

| 特性 | 评分 |
|------|------|
| 权威性 | ⭐⭐⭐⭐⭐ |
| 易用性 | ⭐⭐⭐⭐⭐ |
| 费用 | ⭐⭐⭐⭐⭐ |
| 中文支持 | ⭐⭐ |
| 更新频率 | ⭐⭐⭐⭐⭐ |

**推荐使用场景**：
- ✅ 后端服务增强
- ✅ 健康知识科普
- ✅ 症状快速参考
- ✅ 辅助问诊流程

**不推荐场景**：
- ❌ 纯中文用户产品
- ❌ 实时医疗诊断
- ❌ 高并发查询

---

**下一步**：
1. 测试 API 连通性
2. 集成到后端 API 端点
3. 在小程序中调用后端接口
4. 添加使用统计和监控

如有问题，请查看 `test_medlineplus.py` 的测试输出！
