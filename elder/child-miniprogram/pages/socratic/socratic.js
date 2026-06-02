Page({
  data: {
    inputText: '',
    showModal: false,
    showQuickQuestions: true,
    messages: [
      { id: 1, sender: 'assistant', text: '您好！我是智能健康助手。请问有什么可以帮您的？' }
    ],
    quickQuestions: [
      { tag: '头晕怎么办', text: '我有点头晕' },
      { tag: '睡眠不好', text: '最近睡眠质量不好' },
      { tag: '肩颈酸痛', text: '肩颈经常酸痛' },
      { tag: '食欲不振', text: '最近食欲不好' }
    ],
    scrollInto: '',
    isRecording: false,
    consultationType: '',
    sessionId: null,
    apiBase: 'http://localhost:8000/api'
  },

  onLoad() {
    this.setData({ showModal: false });
  },

  startConsultation(e) {
    const type = e.currentTarget.dataset.type;
    let greeting = '';
    
    switch (type) {
      case 'symptom':
        greeting = '好的，请问老人有什么不舒服的症状呢？可以描述一下具体情况。';
        break;
      case 'followup':
        greeting = '好的，我们来做健康随访。请问老人最近身体状况怎么样？';
        break;
      case 'checkup':
        greeting = '好的，关于常规体检有什么想了解的？比如体检项目、频率等。';
        break;
      case 'medicine':
        greeting = '好的，请问关于用药有什么问题？比如服药时间、药物副作用等。';
        break;
    }
    
    this.setData({
      consultationType: type,
      inputText: '',
      showModal: false,
      showQuickQuestions: false
    });

    setTimeout(() => {
      this.addAssistantMessage(greeting);
    }, 500);
  },

  closeModal() {
    this.setData({ showModal: false });
  },

  onInput(e) {
    this.setData({
      inputText: e.detail.value
    });
  },

  sendMessage() {
    const text = this.data.inputText.trim();
    if (!text) return;

    const newMessage = {
      id: Date.now(),
      sender: 'user',
      text: text
    };

    const newMessages = [...this.data.messages, newMessage];
    this.setData({
      messages: newMessages,
      inputText: '',
      showQuickQuestions: false,
      scrollInto: 'msg-' + (newMessages.length - 1)
    });

    // 判断是否需要调用后端API
    if (!this.data.sessionId && this.data.messages.length <= 2) {
      // 第一次提问，调用start API
      this.startBackendSession(text);
    } else if (this.data.sessionId) {
      // 有session，调用answer API
      this.submitAnswerToBackend(text);
    } else {
      // 使用本地回复逻辑
      setTimeout(() => {
        const reply = this.generateLocalReply(text);
        this.addAssistantMessage(reply);
      }, 800);
    }
  },

  startBackendSession(question) {
    console.log('[DEBUG] 开始问诊会话，问题:', question);
    
    wx.request({
      url: this.data.apiBase + '/socratic/start',
      method: 'POST',
      data: {
        user_id: 'elder_001',
        original_question: question,
        mode: 'symptom_followup'
      },
      header: {
        'content-type': 'application/json'
      },
      success: (res) => {
        console.log('[DEBUG] 后端返回:', res.data);
        
        if (res.data && res.data.session_id) {
          this.setData({
            sessionId: res.data.session_id
          });
          console.log('[DEBUG] 保存session_id:', res.data.session_id);
          
          if (res.data.first_question) {
            this.addAssistantMessage(res.data.first_question);
          }
        } else {
          console.error('[ERROR] 后端没有返回session_id');
          this.addAssistantMessage('抱歉，系统出现问题，请稍后再试。');
        }
      },
      fail: (err) => {
        console.error('[ERROR] API调用失败:', err);
        // 降级到本地回复
        const reply = this.generateLocalReply(question);
        this.addAssistantMessage(reply);
      }
    });
  },

  submitAnswerToBackend(answer) {
    console.log('[DEBUG] 提交回答:', answer);
    console.log('[DEBUG] 当前session_id:', this.data.sessionId);
    
    if (!this.data.sessionId) {
      console.error('[ERROR] 没有session_id，无法提交回答');
      const reply = this.generateLocalReply(answer);
      this.addAssistantMessage(reply);
      return;
    }
    
    wx.request({
      url: this.data.apiBase + '/socratic/answer',
      method: 'POST',
      data: {
        session_id: this.data.sessionId,
        answer: answer
      },
      header: {
        'content-type': 'application/json'
      },
      success: (res) => {
        console.log('[DEBUG] 后端返回:', res.data);
        
        if (res.data) {
          if (res.data.next_question) {
            this.addAssistantMessage(res.data.next_question);
          }
          
          if (res.data.is_completed) {
            console.log('[DEBUG] 问诊完成');
            if (res.data.summary) {
              this.addAssistantMessage('问诊总结：' + res.data.summary);
            }
            if (res.data.recommended_action) {
              this.addAssistantMessage('建议：' + res.data.recommended_action);
            }
            // 清除session
            this.setData({ sessionId: null });
          }
          
          if (res.data.risk_flags && Object.keys(res.data.risk_flags).length > 0) {
            console.log('[DEBUG] 发现风险标记:', res.data.risk_flags);
          }
        } else {
          console.error('[ERROR] 后端返回数据为空');
          this.addAssistantMessage('抱歉，系统出现问题，请稍后再试。');
        }
      },
      fail: (err) => {
        console.error('[ERROR] API调用失败:', err);
        // 降级到本地回复
        const reply = this.generateLocalReply(answer);
        this.addAssistantMessage(reply);
      }
    });
  },

  sendQuickQuestion(e) {
    const text = e.currentTarget.dataset.text;
    this.setData({ inputText: text });
    this.sendMessage();
  },

  addAssistantMessage(text) {
    const newMessage = {
      id: Date.now(),
      sender: 'assistant',
      text: text
    };
    const newMessages = [...this.data.messages, newMessage];
    this.setData({
      messages: newMessages,
      scrollInto: 'msg-' + (newMessages.length - 1)
    });
  },

  generateLocalReply(input) {
    const lowerInput = input.toLowerCase().trim();
    
    if (!lowerInput) {
      return '请告诉我您的问题，我会尽力帮助您。';
    }

    const keywords = [
      { words: ['头晕', '眩晕', '头昏', '头重脚轻'], 
        reply: '头晕可能有多种原因：\n\n**常见原因**：\n• 血压问题（高或低）\n• 颈椎压迫神经\n• 耳石症（头部位置改变时短暂眩晕）\n• 贫血或低血糖\n\n**建议**：\n• 先测量血压\n• 避免突然起立或转头\n• 保证充足睡眠\n• 若频繁发作，建议就医检查' },
      
      { words: ['睡眠', '失眠', '睡不着', '睡不好', '多梦'], 
        reply: '改善睡眠的建议：\n\n**睡前准备**：\n• 睡前1小时远离电子设备\n• 保持卧室安静、黑暗、凉爽\n• 可以听轻柔的音乐或阅读\n\n**日常习惯**：\n• 保持规律作息\n• 白天适当运动\n• 午睡不超过30分钟\n• 避免睡前喝咖啡、浓茶' },
      
      { words: ['肩颈', '颈椎', '脖子', '肩背', '僵硬'], 
        reply: '缓解肩颈酸痛的方法：\n\n**日常护理**：\n• 避免长时间低头或保持同一姿势\n• 每隔1小时起身活动5分钟\n• 保持正确的坐姿和站姿\n\n**缓解方法**：\n• 热敷颈部（每次15-20分钟）\n• 轻柔拉伸颈部\n• 按摩周围肌肉' },
      
      { words: ['食欲', '吃饭', '胃口', '吃饭香', '没胃口'], 
        reply: '改善食欲的建议：\n\n**饮食调整**：\n• 少食多餐，避免一次吃太多\n• 食物多样化，增加色彩和风味\n• 饭前半小时喝一杯温水\n\n**环境营造**：\n• 保持用餐环境整洁舒适\n• 与家人一起用餐\n• 减少用餐时的干扰' },
      
      { words: ['血压', '高血压', '低血压'], 
        reply: '血压管理建议：\n\n**生活方式**：\n• 低盐饮食（每天不超过5克）\n• 规律运动（每周至少150分钟）\n• 戒烟限酒\n• 保持健康体重\n\n**用药注意**：\n• 遵医嘱按时服药\n• 不要擅自停药或换药\n• 定期监测血压' },
      
      { words: ['血糖', '糖尿病', '高血糖'], 
        reply: '糖尿病管理要点：\n\n**饮食控制**：\n• 控制主食量，粗细搭配\n• 多吃蔬菜，适量水果\n• 定时定量，少食多餐\n\n**运动建议**：\n• 饭后半小时散步\n• 每周至少150分钟中等强度运动\n• 避免空腹运动' },
      
      { words: ['心脏', '心慌', '胸闷', '心悸', '心跳', '心绞痛', '心梗', '心肌梗死', '胸痛', '心跳快', '心跳慢', '心律不齐', '早搏'], 
        reply: '心脏健康注意事项：\n\n**常见症状**：\n• 心慌、心悸、心跳过快或过慢\n• 胸闷、胸痛（特别是压榨性疼痛）\n• 心绞痛（胸骨后压榨感，可能放射到肩背）\n• 气短、呼吸困难\n• 心律不齐、早搏\n\n**紧急情况**：\n• 突发剧烈胸痛超过15分钟\n• 疼痛放射到肩背、手臂、颈部\n• 伴有大汗、呼吸困难、恶心\n\n**建议**：\n• 出现不适立即休息\n• 随身携带急救药物（如硝酸甘油，遵医嘱）\n• 定期做心电图和心脏检查\n• 控制血压、血脂、血糖' },
      
      { words: ['感冒', '发烧', '咳嗽', '流鼻涕', '喉咙痛'], 
        reply: '感冒护理建议：\n\n**家庭护理**：\n• 多休息，保证睡眠\n• 多喝水，保持湿润\n• 清淡饮食\n• 保持室内通风\n\n**就医指征**：\n• 持续高烧不退\n• 咳嗽带痰或血丝\n• 呼吸困难' },
      
      { words: ['关节', '膝盖', '腿疼', '关节痛', '关节炎', '风湿', '骨质增生'], 
        reply: '关节护理建议：\n\n**日常保护**：\n• 避免长时间站立或行走\n• 上下楼梯用扶手\n• 控制体重减轻关节负担\n\n**缓解方法**：\n• 热敷或冷敷（急性炎症用冷敷）\n• 适当的关节活动和拉伸\n• 遵医嘱使用护具\n\n**就医指征**：\n• 关节红肿发热\n• 活动受限或畸形\n• 疼痛持续加重' },
      
      { words: ['记忆力', '健忘', '记不住', '老年痴呆', '阿尔茨海默', '认知'], 
        reply: '记忆力维护建议：\n\n**大脑训练**：\n• 多读书、看报\n• 玩益智游戏（如拼图、象棋）\n• 学习新技能\n\n**生活习惯**：\n• 保持社交活动\n• 规律运动\n• 保证充足睡眠\n\n**注意事项**：\n• 记忆力减退是正常现象，但突然严重下降需就医\n• 定期体检关注认知功能' },
      
      { words: ['便秘', '大便', '排便', '拉肚子', '腹泻', '肠胃'], 
        reply: '肠道健康建议：\n\n**便秘改善**：\n• 多喝水（每天1500毫升以上）\n• 多吃膳食纤维（蔬菜、水果、粗粮）\n• 养成定时排便习惯\n• 适当运动\n\n**腹泻注意**：\n• 补充水分和电解质\n• 清淡饮食（粥、面条等）\n• 注意饮食卫生\n\n**就医指征**：\n• 便秘持续超过3天\n• 腹泻带血或黏液\n• 伴有腹痛发烧' },
      
      { words: ['眼睛', '视力', '眼花', '眼干', '眼涩', '白内障', '青光眼'], 
        reply: '眼部健康建议：\n\n**日常保护**：\n• 避免长时间看屏幕\n• 每隔一小时远眺5分钟\n• 保持合适的阅读距离和光线\n\n**症状关注**：\n• 视力突然下降\n• 眼前出现黑影或闪光\n• 眼睛疼痛、红肿\n\n**定期检查**：\n• 每年至少一次眼科检查\n• 65岁以上建议增加检查频率' },
      
      { words: ['牙齿', '牙龈', '牙疼', '口腔', '牙周'], 
        reply: '口腔健康建议：\n\n**日常护理**：\n• 每天刷牙至少2次\n• 使用牙线清洁牙缝\n• 定期洗牙（每年1-2次）\n\n**症状关注**：\n• 牙龈出血、红肿\n• 牙齿松动、疼痛\n• 口臭持续不缓解\n\n**饮食注意**：\n• 减少甜食和酸性食物\n• 饭后漱口' }
    ];

    for (const item of keywords) {
      for (const word of item.words) {
        if (lowerInput.includes(word)) {
          return item.reply;
        }
      }
    }

    const casualResponses = [
      '我不太理解您说的内容呢，请问可以换一种说法吗？',
      '您说的这个我还不太熟悉，请问可以解释一下吗？',
      '嗯...这个问题我需要想想，您可以先说说主要想了解哪方面的健康问题？',
      '您说的内容很有趣！不过我主要关注健康问题，请问有什么健康方面的问题需要咨询吗？',
      '抱歉，我可能没听清楚，您可以再说说吗？',
      '我是健康助手，主要关注健康相关的问题。请问有什么关于健康方面的问题吗？'
    ];

    return casualResponses[Math.floor(Math.random() * casualResponses.length)];
  },

  toggleVoice() {
    this.setData({ isRecording: !this.data.isRecording });
    
    if (this.data.isRecording) {
      wx.showToast({
        title: '正在录音，请说话...',
        icon: 'none'
      });

      setTimeout(() => {
        this.setData({
          isRecording: false,
          inputText: '最近身体有点不舒服'
        });
        wx.showToast({
          title: '语音识别完成',
          icon: 'success'
        });
      }, 2000);
    }
  }
});