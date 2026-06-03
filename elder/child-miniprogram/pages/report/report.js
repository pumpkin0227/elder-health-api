const API_BASE_URL = 'http://localhost:8000';

Page({
  data: {
    elders: [],
    currentElderIndex: 0,
    currentElder: {},
    reportTypes: ['周报', '月报', '年报', '问诊记录'],
    currentReportTypeIndex: 0,
    trendTab: 'week',
    riskScore: 55,
    gaitScore: 65,
    cognitionScore: 70,
    voiceScore: 60,
    reactionScore: 68,
    gaitTrend: '→',
    cognitionTrend: '↑',
    voiceTrend: '↓',
    reactionTrend: '↓',
    gaitTrendClass: 'trend-stable',
    cognitionTrendClass: 'trend-up',
    voiceTrendClass: 'trend-down',
    reactionTrendClass: 'trend-down',
    gaitDetails: {
      stepLength: 75.5,
      stepFrequency: 85,
      symmetry: 88,
      armSwing: 45,
      stepLengthPercent: 75,
      stepFrequencyPercent: 85
    },
    cognitionDetails: {
      memoryScore: 75,
      reactionTime: 550
    },
    voiceDetails: {
      logicScore: 65,
      emotion: '积极'
    },
    suggestions: [
      '建议增加日常步行锻炼，每天至少30分钟',
      '鼓励老人进行认知训练游戏，每周3-5次',
      '多与老人交流，关注其情绪变化',
      '定期带老人进行体检，监测健康状况'
    ],
    smartSuggestion: {
      title: '智能建议',
      content: '父亲步态对称性下降，建议增加平衡训练，可点击查看训练视频'
    },
    consultationRecords: []
  },

  onLoad: function() {
    this.loadUserData();
    this.loadReportData();
  },

  onShow: function() {
    if (this.data.reportTypes[this.data.currentReportTypeIndex] === '问诊记录') {
      this.loadConsultationRecords();
    }
  },

  loadUserData: function() {
    const userInfo = wx.getStorageSync('userInfo');
    if (userInfo) {
      this.setData({
        elders: userInfo.elders.map(elder => elder.name),
        currentElder: userInfo.elders[0],
        currentElderIndex: 0
      });
      this.loadReportData();
    } else {
      const mockElders = [
        { name: '父亲', age: 68 },
        { name: '母亲', age: 65 }
      ];
      this.setData({
        elders: mockElders.map(elder => elder.name),
        currentElder: mockElders[0],
        currentElderIndex: 0
      });
      this.loadReportData();
    }
  },

  loadReportData: function() {
    const elderName = this.data.currentElder.name || '父亲';
    const reportType = this.data.reportTypes[this.data.currentReportTypeIndex];
    
    this.updateReportData(elderName, reportType);
  },

  updateReportData: function(elderName, reportType) {
    let riskScore, gaitScore, cognitionScore, voiceScore;
    let gaitDetails, cognitionDetails, voiceDetails;
    let suggestions;
    
    if (elderName === '母亲') {
      if (reportType === '周报') {
        riskScore = 55;
        gaitScore = 70;
        cognitionScore = 65;
        voiceScore = 50;
        gaitDetails = {
          stepLength: 78.2,
          stepFrequency: 88,
          symmetry: 90,
          armSwing: 48
        };
        cognitionDetails = {
          memoryScore: 72,
          reactionTime: 580
        };
        voiceDetails = {
          logicScore: 55,
          emotion: '中性'
        };
        suggestions = [
          '建议增加语音训练，每天朗读15分钟',
          '鼓励老人多参与社交活动，保持大脑活跃',
          '注意观察老人的情绪变化，及时进行心理疏导',
          '建议进行简单的记忆力训练，如记忆卡片游戏'
        ];
      } else if (reportType === '月报') {
        riskScore = 60;
        gaitScore = 68;
        cognitionScore = 70;
        voiceScore = 55;
        gaitDetails = {
          stepLength: 77.5,
          stepFrequency: 86,
          symmetry: 89,
          armSwing: 46
        };
        cognitionDetails = {
          memoryScore: 75,
          reactionTime: 560
        };
        voiceDetails = {
          logicScore: 60,
          emotion: '积极'
        };
        suggestions = [
          '语音能力有所提升，但仍需持续训练',
          '建议增加户外活动时间，每天至少1小时',
          '保持良好的作息习惯，保证充足的睡眠时间',
          '定期监测血压和血糖，预防慢性疾病'
        ];
      } else if (reportType === '年报') {
        riskScore = 58;
        gaitScore = 72;
        cognitionScore = 75;
        voiceScore = 62;
        gaitDetails = {
          stepLength: 79.0,
          stepFrequency: 90,
          symmetry: 91,
          armSwing: 50
        };
        cognitionDetails = {
          memoryScore: 80,
          reactionTime: 520
        };
        voiceDetails = {
          logicScore: 65,
          emotion: '积极'
        };
        suggestions = [
          '整体健康状况良好，继续保持现有生活方式',
          '建议增加有氧运动，如散步、太极拳等',
          '保持社交活动，增强认知能力',
          '定期体检，及时发现和处理健康问题'
        ];
      } else {
        riskScore = 55;
        gaitScore = 70;
        cognitionScore = 68;
        voiceScore = 52;
        gaitDetails = {
          stepLength: 77.9,
          stepFrequency: 88,
          symmetry: 90,
          armSwing: 48
        };
        cognitionDetails = {
          memoryScore: 75,
          reactionTime: 553
        };
        voiceDetails = {
          logicScore: 58,
          emotion: '中性'
        };
        suggestions = [
          '建议定期进行健康问诊，跟踪健康状况',
          '保持良好的生活习惯和社交活动',
          '定期进行认知和语音训练',
          '关注老人的情绪和心理状态'
        ];
      }
    } else if (elderName === '父亲') {
      if (reportType === '周报') {
        riskScore = 65;
        gaitScore = 55;
        cognitionScore = 75;
        voiceScore = 68;
        gaitDetails = {
          stepLength: 72.5,
          stepFrequency: 78,
          symmetry: 82,
          armSwing: 40
        };
        cognitionDetails = {
          memoryScore: 78,
          reactionTime: 510
        };
        voiceDetails = {
          logicScore: 70,
          emotion: '积极'
        };
        suggestions = [
          '建议增加步态训练，改善步幅和步频',
          '鼓励老人进行平衡训练，预防跌倒',
          '保持良好的饮食习惯，控制体重',
          '建议定期测量血压，预防心血管疾病'
        ];
      } else if (reportType === '月报') {
        riskScore = 62;
        gaitScore = 58;
        cognitionScore = 78;
        voiceScore = 70;
        gaitDetails = {
          stepLength: 73.8,
          stepFrequency: 80,
          symmetry: 84,
          armSwing: 42
        };
        cognitionDetails = {
          memoryScore: 80,
          reactionTime: 490
        };
        voiceDetails = {
          logicScore: 72,
          emotion: '积极'
        };
        suggestions = [
          '步态状况有所改善，继续进行相关训练',
          '建议增加力量训练，增强下肢肌肉力量',
          '保持大脑活跃，参与益智游戏和社交活动',
          '定期检查视力和听力，及时调整辅助设备'
        ];
      } else if (reportType === '年报') {
        riskScore = 60;
        gaitScore = 62;
        cognitionScore = 80;
        voiceScore = 75;
        gaitDetails = {
          stepLength: 75.0,
          stepFrequency: 82,
          symmetry: 86,
          armSwing: 44
        };
        cognitionDetails = {
          memoryScore: 82,
          reactionTime: 480
        };
        voiceDetails = {
          logicScore: 75,
          emotion: '积极'
        };
        suggestions = [
          '整体健康状况稳定，继续保持良好的生活习惯',
          '建议增加有氧运动和力量训练的结合',
          '保持社交活动，增强认知能力',
          '定期体检，关注心血管健康'
        ];
      } else {
        riskScore = 62;
        gaitScore = 58;
        cognitionScore = 78;
        voiceScore = 71;
        gaitDetails = {
          stepLength: 73.8,
          stepFrequency: 80,
          symmetry: 84,
          armSwing: 42
        };
        cognitionDetails = {
          memoryScore: 80,
          reactionTime: 493
        };
        voiceDetails = {
          logicScore: 72,
          emotion: '积极'
        };
        suggestions = [
          '建议关注步态健康，定期进行步态训练',
          '保持认知活跃，参与社交和益智活动',
          '关注语音和沟通能力的发展',
          '整体健康状况良好，继续保持'
        ];
      }
    } else {
      riskScore = 55;
      gaitScore = 65;
      cognitionScore = 70;
      voiceScore = 60;
      gaitDetails = {
        stepLength: 75.5,
        stepFrequency: 85,
        symmetry: 88,
        armSwing: 45
      };
      cognitionDetails = {
        memoryScore: 75,
        reactionTime: 550
      };
      voiceDetails = {
        logicScore: 65,
        emotion: '积极'
      };
      suggestions = [
        '建议增加日常步行锻炼，每天至少30分钟',
        '鼓励老人进行认知训练游戏，每周3-5次',
        '多与老人交流，关注其情绪变化',
        '定期带老人进行体检，监测健康状况'
      ];
    }
    
    this.setData({
      riskScore,
      gaitScore,
      cognitionScore,
      voiceScore,
      gaitDetails,
      cognitionDetails,
      voiceDetails,
      suggestions
    });
  },

  bindElderChange: function(e) {
    const index = e.detail.value;
    const userInfo = wx.getStorageSync('userInfo');
    const elders = userInfo ? userInfo.elders : [
      { name: '父亲', age: 68 },
      { name: '母亲', age: 65 }
    ];
    
    this.setData({
      currentElderIndex: index,
      currentElder: elders[index]
    });
    
    this.loadReportData();
  },

  bindReportTypeChange: function(e) {
    const index = e.detail.value;
    this.setData({
      currentReportTypeIndex: index
    });
    
    const reportType = this.data.reportTypes[index];
    if (reportType === '问诊记录') {
      this.loadConsultationRecords();
    } else {
      this.loadReportData();
    }
  },

  getRiskColor: function(score) {
    if (score < 40) return '#48BB78';
    if (score < 60) return '#F6AD55';
    return '#E53E3E';
  },

  getRiskLevel: function(score) {
    if (score < 40) return '低风险';
    if (score < 60) return '中风险';
    return '高风险';
  },

  getRiskLevelClass: function(score) {
    if (score < 40) return 'tag-green';
    if (score < 60) return 'tag-orange';
    return 'tag-red';
  },

  getRiskDesc: function(score) {
    if (score < 40) return '健康状况良好，保持现有生活方式';
    if (score < 60) return '需要适当关注，建议调整生活习惯';
    return '建议及时就医，进行专业检查';
  },

  getRiskStatus: function(score) {
    if (score < 40) return 'success';
    if (score < 60) return 'warning';
    return 'danger';
  },

  setTrendTab: function(e) {
    const tab = e.currentTarget.dataset.tab;
    this.setData({
      trendTab: tab
    });
  },

  onViewTrainingVideo: function() {
    wx.showToast({
      title: '正在打开训练视频',
      icon: 'loading'
    });
  },

  onBookDoctor: function() {
    wx.showToast({
      title: '正在预约医生',
      icon: 'loading'
    });
  },

  loadConsultationRecords: function() {
    const that = this;
    
    wx.showLoading({
      title: '加载中...',
    });

    const userId = 'elder_001';

    wx.request({
      url: `${API_BASE_URL}/user/${userId}/sessions?limit=20`,
      method: 'GET',
      success: function(res) {
        wx.hideLoading();
        
        if (res.data && Array.isArray(res.data)) {
          const records = res.data.map(session => {
            return {
              id: session.session_id,
              mode: session.mode === 'symptom_followup' ? '症状问诊' : '快速筛查',
              originalQuestion: session.original_question || '日常检查',
              riskFlags: session.risk_flags || [],
              summary: session.summary || '',
              recommendedAction: session.recommended_action || '',
              isCompleted: session.is_completed,
              pushedToChild: session.pushed_to_child,
              createdAt: session.created_at,
              qaPairs: session.qa_pairs || []
            };
          });
          
          that.setData({
            consultationRecords: records
          });
        } else {
          that.setData({
            consultationRecords: that.getMockConsultationRecords()
          });
        }
      },
      fail: function(err) {
        wx.hideLoading();
        console.error('加载问诊记录失败:', err);
        that.setData({
          consultationRecords: that.getMockConsultationRecords()
        });
      }
    });
  },

  getMockConsultationRecords: function() {
    return [
      {
        id: 'session_001',
        mode: '症状问诊',
        originalQuestion: '我头晕',
        riskFlags: ['跌倒风险'],
        summary: '老人主诉头晕，体位改变时加重，提示可能与血压变化或前庭功能相关。',
        recommendedAction: '建议监测血压，若症状持续请就医检查。',
        isCompleted: true,
        pushedToChild: true,
        createdAt: '2026-05-30 09:15',
        qaPairs: [
          { question: '是感觉天旋地转，还是头重脚轻？', answer: '天旋地转' },
          { question: '转头或者翻身的时候会加重吗？', answer: '会' },
          { question: '有没有伴随耳鸣或者听不清？', answer: '没有' },
          { question: '最近有没有测量过血压？', answer: '没有' },
          { question: '有没有摔倒过或者差点摔倒？', answer: '差点摔倒' }
        ]
      },
      {
        id: 'session_002',
        mode: '快速筛查',
        originalQuestion: '每日健康筛查',
        riskFlags: [],
        summary: '今日健康检查完成，无明显异常。',
        recommendedAction: '保持良好作息，按时服药。',
        isCompleted: true,
        pushedToChild: true,
        createdAt: '2026-05-29 10:00',
        qaPairs: [
          { question: '您今天感觉怎么样？', answer: '挺好的' },
          { question: '昨天晚上睡得好吗？', answer: '睡得还行' },
          { question: '有没有按时吃药？', answer: '按时吃了' },
          { question: '今天有没有哪里不舒服？', answer: '没有' },
          { question: '有没有出门活动一下？', answer: '出去散步了' }
        ]
      }
    ];
  },

  viewConsultationDetail: function(e) {
    const recordId = e.currentTarget.dataset.id;
    const records = this.data.consultationRecords;
    const record = records.find(r => r.id === recordId);
    
    if (record) {
      const qaPairsString = encodeURIComponent(JSON.stringify(record.qaPairs));
      wx.navigateTo({
        url: `/pages/chat/chat?sessionId=${recordId}&viewOnly=true&qaPairs=${qaPairsString}`
      });
    }
  },

  onExportReport: function() {
    wx.showModal({
      title: '导出报告',
      content: '确定要导出健康报告吗？',
      confirmText: '导出',
      cancelText: '取消',
      success: (res) => {
        if (res.confirm) {
          wx.showToast({
            title: '报告导出中...',
            icon: 'loading'
          });
          setTimeout(() => {
            wx.showToast({
              title: '导出成功',
              icon: 'success'
            });
          }, 2000);
        }
      }
    });
  },

  onShareReport: function() {
    wx.showShareMenu({
      withShareTicket: true,
      menus: ['shareAppMessage', 'shareTimeline']
    });
    wx.showToast({
      title: '点击右上角分享',
      icon: 'none'
    });
  }
});
