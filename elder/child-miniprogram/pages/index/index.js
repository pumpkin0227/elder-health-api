const API_BASE_URL = 'http://localhost:8000/api';

Page({
  data: {
    elders: [],
    currentElderIndex: 0,
    currentElder: {},
    gaitStatus: '正常',
    cognitionStatus: '正常',
    voiceStatus: '正常',
    gaitScore: 85,
    cognitionScore: 75,
    voiceScore: 80,
    gaitTrend: '→',
    cognitionTrend: '↑',
    voiceTrend: '↓',
    gaitTrendClass: 'trend-stable',
    cognitionTrendClass: 'trend-up',
    voiceTrendClass: 'trend-down',
    healthScore: 80,
    healthProgress: 288,
    healthRingColor: '#48BB78',
    alerts: [],
    hasFallAlert: false,
    fallAlert: null,
    smartSuggestion: {
      title: '智能预警助手',
      content: '父亲步态对称性下降22%，建议增加平衡训练，可点击查看训练视频'
    }
  },

  onLoad: function() {
    this.loadUserData();
    this.loadFallAlerts();
  },

  onShow: function() {
    this.loadUserData();
  },

  loadUserData: function() {
    const userInfo = wx.getStorageSync('userInfo');
    if (userInfo) {
      this.setData({
        elders: userInfo.elders.map(elder => elder.name),
        currentElder: userInfo.elders[0],
        currentElderIndex: 0
      });
      this.updateElderData();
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
      this.updateElderData();
    }
  },

  updateElderData: function() {
    const currentElder = this.data.currentElder;
    if (!currentElder || !currentElder.name) return;
    
    this.updateHealthStatus(currentElder.name);
    this.loadAlerts(currentElder.name);
  },

  updateHealthStatus: function(elderName) {
    let gaitStatus, cognitionStatus, voiceStatus;
    let gaitScore, cognitionScore, voiceScore;
    let gaitTrend, cognitionTrend, voiceTrend;
    
    if (elderName === '母亲') {
      gaitStatus = '正常';
      cognitionStatus = '正常';
      voiceStatus = '警告';
      gaitScore = 88;
      cognitionScore = 78;
      voiceScore = 62;
      gaitTrend = '↑';
      gaitTrendClass: 'trend-up',
      cognitionTrend = '→';
      voiceTrend = '↓';
    } else if (elderName === '父亲') {
      gaitStatus = '警告';
      cognitionStatus = '正常';
      voiceStatus = '正常';
      gaitScore = 65;
      cognitionScore = 82;
      voiceScore = 75;
      gaitTrend = '↓';
      gaitTrendClass: 'trend-down',
      cognitionTrend = '↑';
      voiceTrend = '→';
    } else {
      gaitStatus = '正常';
      cognitionStatus = '正常';
      voiceStatus = '正常';
      gaitScore = 80;
      cognitionScore = 75;
      voiceScore = 78;
      gaitTrend = '→';
      gaitTrendClass: 'trend-stable',
      cognitionTrend = '↑';
      voiceTrend = '↑';
    }
    
    const healthScore = Math.round((gaitScore + cognitionScore + voiceScore) / 3);
    const healthProgress = Math.round(healthScore * 3.6);
    const healthRingColor = healthScore >= 75 ? '#48BB78' : healthScore >= 60 ? '#F6AD55' : '#E53E3E';
    
    this.setData({
      gaitStatus,
      cognitionStatus,
      voiceStatus,
      gaitScore,
      cognitionScore,
      voiceScore,
      gaitTrend,
      gaitTrendClass: gaitTrend === '↑' ? 'trend-up' : gaitTrend === '↓' ? 'trend-down' : 'trend-stable',
      cognitionTrend,
      cognitionTrendClass: cognitionTrend === '↑' ? 'trend-up' : cognitionTrend === '↓' ? 'trend-down' : 'trend-stable',
      voiceTrend,
      voiceTrendClass: voiceTrend === '↑' ? 'trend-up' : voiceTrend === '↓' ? 'trend-down' : 'trend-stable',
      healthScore,
      healthProgress,
      healthRingColor
    });
  },

  loadAlerts: function(elderName) {
    const allAlerts = [
      {
        id: 'alert001',
        type: '语音异常',
        level: 'high',
        message: '母亲的语音逻辑得分连续3天下降，建议关注',
        time: '今天 14:30',
        elderName: '母亲'
      },
      {
        id: 'alert002',
        type: '步态异常',
        level: 'medium',
        message: '父亲的步幅对称性异常，可能与平衡能力下降相关',
        time: '昨天 09:15',
        elderName: '父亲'
      },
      {
        id: 'alert003',
        type: '认知下降',
        level: 'low',
        message: '母亲的记忆配对游戏得分下降，完成时间比上周增加12%',
        time: '前天 16:45',
        elderName: '母亲'
      }
    ];
    
    const filteredAlerts = allAlerts.filter(alert => alert.elderName === elderName);
    
    this.setData({
      alerts: filteredAlerts
    });
  },

  loadFallAlerts: function() {
    const mockFallAlert = {
      time: '10分钟前',
      location: '客厅',
      hasLocation: true
    };
    
    this.setData({
      hasFallAlert: false,
      fallAlert: mockFallAlert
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
    
    this.updateElderData();
  },

  getStatusClass: function(status) {
    if (status === '正常') return 'success';
    if (status === '警告') return 'warning';
    return 'danger';
  },

  getProgressClass: function(status) {
    if (status === '正常') return 'success';
    if (status === '警告') return 'warning';
    return 'danger';
  },

  getStatusColor: function(status) {
    if (status === '正常') return 'linear-gradient(135deg, #68D391 0%, #48BB78 100%)';
    if (status === '警告') return 'linear-gradient(135deg, #FBD38D 0%, #F6AD55 100%)';
    return 'linear-gradient(135deg, #FC8181 0%, #E53E3E 100%)';
  },

  getAlertClass: function(level) {
    if (level === 'high') return 'alert-card';
    if (level === 'medium') return 'warning-card';
    return 'normal-card';
  },

  getAlertBadgeClass: function(level) {
    if (level === 'high') return 'tag-red';
    if (level === 'medium') return 'tag-orange';
    return 'tag-green';
  },

  navigateToReport: function() {
    wx.navigateTo({
      url: '/pages/report/report'
    });
  },

  navigateToAlert: function() {
    wx.navigateTo({
      url: '/pages/alert/alert'
    });
  },

  navigateToSettings: function() {
    wx.navigateTo({
      url: '/pages/settings/settings'
    });
  },

  navigateToCompanion: function() {
    wx.navigateTo({
      url: '/pages/companion/companion'
    });
  },

  navigateToSocratic: function() {
    wx.navigateTo({
      url: '/pages/socratic/socratic'
    });
  },

  onQuickCall: function() {
    wx.showModal({
      title: '一键呼叫',
      content: `确定要呼叫 ${this.data.currentElder.name} 吗？`,
      confirmText: '呼叫',
      cancelText: '取消',
      success: (res) => {
        if (res.confirm) {
          wx.showToast({
            title: '正在呼叫...',
            icon: 'loading'
          });
          setTimeout(() => {
            wx.showToast({
              title: '已发起呼叫',
              icon: 'success'
            });
          }, 1500);
        }
      }
    });
  },

  onVideoCall: function() {
    wx.showModal({
      title: '视频通话',
      content: `确定要与 ${this.data.currentElder.name} 进行视频通话吗？`,
      confirmText: '拨打',
      cancelText: '取消',
      success: (res) => {
        if (res.confirm) {
          wx.showToast({
            title: '正在连接...',
            icon: 'loading'
          });
        }
      }
    });
  },

  onVoiceMessage: function() {
    wx.navigateTo({
      url: '/pages/chat/chat?mode=voice'
    });
  },

  onCheckIn: function() {
    wx.showModal({
      title: '健康打卡',
      content: '为父母完成今日健康打卡，记录您的关爱',
      confirmText: '打卡',
      cancelText: '取消',
      success: (res) => {
        if (res.confirm) {
          wx.showModal({
            title: '打卡成功 🎉',
            content: `您已完成对 ${this.data.currentElder.name} 的健康打卡`,
            showCancel: false
          });
        }
      }
    });
  },

  onSmartAssistant: function() {
    wx.showModal({
      title: '智能预警助手',
      content: '基于AI分析，为您提供个性化的健康预警和建议',
      confirmText: '查看详情',
      cancelText: '稍后',
      success: (res) => {
        if (res.confirm) {
          wx.showToast({
            title: '功能开发中',
            icon: 'none'
          });
        }
      }
    });
  },

  onFallAlertCall: function() {
    wx.showModal({
      title: '紧急呼叫',
      content: '确定要立即呼叫您的父母吗？',
      confirmText: '呼叫',
      cancelText: '取消',
      success: (res) => {
        if (res.confirm) {
          wx.showToast({
            title: '正在呼叫...',
            icon: 'loading'
          });
        }
      }
    });
  },

  onFallAlertLocation: function() {
    wx.showModal({
      title: '查看位置',
      content: '父母最后出现的位置在：客厅',
      confirmText: '知道了',
      showCancel: false
    });
  },

  onViewAlertDetail: function(e) {
    const alertId = e.currentTarget.dataset.id;
    wx.showModal({
      title: '预警详情',
      content: '这里显示预警的详细信息和建议操作',
      confirmText: '知道了',
      showCancel: false
    });
  },

  onCallElder: function() {
    this.onQuickCall();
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

  onHealthDetail: function(e) {
    const type = e.currentTarget.dataset.type;
    wx.showModal({
      title: type === 'gait' ? '步态健康详情' : type === 'cognition' ? '认知能力详情' : '语音健康详情',
      content: '这里显示详细的健康数据和建议',
      confirmText: '知道了',
      showCancel: false
    });
  }
});
