const API_BASE_URL = 'http://localhost:8000';

Page({
  data: {
    messages: [],
    inputValue: '',
    progress: 0,
    progressPercent: 0,
    sessionId: '',
    hasResult: false,
    riskFlags: [],
    summary: '',
    recommendation: '',
    mode: 'symptom_followup',
    originalQuestion: '',
    viewOnly: false,
  },

  onLoad: function (options) {
    const viewOnly = options.viewOnly === 'true';
    
    if (viewOnly) {
      // 查看模式
      this.setData({
        viewOnly: true,
        sessionId: options.sessionId || '',
      });
      
      // 从参数中获取问答对
      if (options.qaPairs) {
        try {
          const qaPairs = JSON.parse(decodeURIComponent(options.qaPairs));
          const messages = [];
          
          qaPairs.forEach((qa, index) => {
            messages.push({ text: qa.question, isAI: true });
            if (qa.answer) {
              messages.push({ text: qa.answer, isAI: false });
            }
          });
          
          this.setData({
            messages: messages,
            progress: qaPairs.length,
            progressPercent: 100,
            hasResult: true,
          });
        } catch (e) {
          console.error('解析问答对失败:', e);
        }
      } else if (options.sessionId) {
        // 如果有sessionId，从服务器加载
        this.loadSessionDetail(options.sessionId);
      }
    } else {
      // 正常问诊模式
      const mode = options.mode || 'symptom_followup';
      const question = decodeURIComponent(options.question || '头晕');
      
      this.setData({
        mode: mode,
        originalQuestion: question,
      });

      this.startSession(mode, question);
    }
  },

  // 加载会话详情（查看模式）
  loadSessionDetail: function(sessionId) {
    const that = this;
    
    wx.showLoading({ title: '加载中...' });
    
    wx.request({
      url: `${API_BASE_URL}/session/${sessionId}`,
      method: 'GET',
      success: function(res) {
        wx.hideLoading();
        
        if (res.data) {
          const session = res.data;
          const messages = [];
          
          if (session.qa_pairs && session.qa_pairs.length > 0) {
            session.qa_pairs.forEach((qa) => {
              messages.push({ text: qa.question, isAI: true });
              if (qa.answer) {
                messages.push({ text: qa.answer, isAI: false });
              }
            });
          }
          
          const riskNames = {
            fall_risk: '跌倒风险',
            cognitive_risk: '认知下降',
            medication_risk: '药物副作用',
            emergency: '紧急情况',
          };
          
          const riskFlags = (session.risk_flags || []).map((flag) => riskNames[flag] || flag);
          
          that.setData({
            messages: messages,
            progress: session.qa_pairs ? session.qa_pairs.length : 0,
            progressPercent: 100,
            hasResult: session.is_completed,
            riskFlags: riskFlags,
            summary: session.summary || '',
            recommendation: session.recommended_action || '',
          });
        }
      },
      fail: function(err) {
        wx.hideLoading();
        console.error('加载会话详情失败:', err);
        wx.showToast({
          title: '加载失败',
          icon: 'none'
        });
      }
    });
  },

  startSession: async function (mode, question) {
    wx.showLoading({ title: '正在连接...' });
    console.log('开始会话:', mode, question);

    try {
      const response = await this.makeRequest(`${API_BASE_URL}/api/socratic/start`, {
        user_id: 'miniprogram_user',
        original_question: question,
        mode: mode,
      });

      console.log('启动成功:', response);

      this.setData({
        sessionId: response.session_id,
        messages: [{ text: response.first_question, isAI: true }],
        progress: 1,
        progressPercent: 20,
      });

      wx.hideLoading();
      wx.showToast({ title: '连接成功', icon: 'success' });
    } catch (error) {
      wx.hideLoading();
      console.error('启动会话失败:', error);
      wx.showModal({
        title: '连接失败',
        content: `错误: ${error.message || '无法连接到服务器'}\n\n请检查：\n1. 后端服务是否启动\n2. IP 地址是否正确\n3. 防火墙是否允许`,
        showCancel: false
      });
    }
  },

  makeRequest: function(url, data) {
    return new Promise((resolve, reject) => {
      wx.request({
        url: url,
        method: 'POST',
        data: data,
        header: { 'Content-Type': 'application/json' },
        success: (res) => {
          console.log('响应状态:', res.statusCode);
          console.log('响应数据:', res.data);
          
          if (res.statusCode === 200) {
            resolve(res.data);
          } else {
            reject(new Error(`服务器错误: ${res.statusCode}`));
          }
        },
        fail: (err) => {
          console.error('请求失败:', err);
          reject(new Error(`网络错误: ${err.errMsg}`));
        }
      });
    });
  },

  onInput: function (e) {
    this.setData({ inputValue: e.detail.value });
  },

  sendAnswer: async function () {
    if (this.data.viewOnly) {
      return;
    }
    
    const answer = this.data.inputValue.trim();
    if (!answer) {
      wx.showToast({ title: '请输入内容', icon: 'none' });
      return;
    }

    this.setData({
      messages: [...this.data.messages, { text: answer, isAI: false }],
      inputValue: '',
    });

    wx.showLoading({ title: '处理中...' });

    try {
      const response = await this.makeRequest(`${API_BASE_URL}/api/socratic/answer`, {
        session_id: this.data.sessionId,
        answer: answer,
        thinking_time: 2.5,
      });

      const newProgress = this.data.progress + 1;

      if (response.is_completed) {
        const riskNames = {
          fall_risk: '跌倒风险',
          cognitive_risk: '认知下降',
          medication_risk: '药物副作用',
          emergency: '紧急情况',
        };

        const riskFlags = (response.risk_flags || []).map((flag) => riskNames[flag] || flag);

        this.setData({
          progress: newProgress,
          progressPercent: Math.min(newProgress * 20, 100),
          hasResult: true,
          riskFlags: riskFlags,
          summary: response.summary || '',
          recommendation: response.recommended_action || '',
        });

        wx.hideLoading();
        wx.showToast({ title: '问诊完成', icon: 'success' });
      } else if (response.next_question) {
        this.setData({
          messages: [...this.data.messages, { text: response.next_question, isAI: true }],
          progress: newProgress,
          progressPercent: Math.min(newProgress * 20, 100),
        });
        wx.hideLoading();
      } else {
        wx.hideLoading();
        wx.showToast({ title: '收到空白响应', icon: 'none' });
      }
    } catch (error) {
      wx.hideLoading();
      console.error('提交回答失败:', error);
      wx.showModal({
        title: '提交失败',
        content: `错误: ${error.message}`,
        showCancel: false
      });
    }
  },

  goBack: function () {
    wx.navigateBack();
  },
});