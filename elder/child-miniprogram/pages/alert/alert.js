Page({
  data: {
    alerts: [],
    gaitAlert: true,
    cognitionAlert: true,
    voiceAlert: true,
    silentStart: '22:00',
    silentEnd: '07:00'
  },

  onLoad: function() {
    this.loadAlerts();
    this.loadAlertSettings();
  },

  loadAlerts: function() {
    // 模拟预警数据
    const mockAlerts = [
      {
        id: 'alert001',
        type: '语音异常',
        message: '母亲的语音逻辑得分连续3天下降，建议关注。最近一次得分：65分，比上周下降15%。',
        time: '2026-04-20 14:30',
        elderName: '母亲',
        level: 'medium'
      },
      {
        id: 'alert002',
        type: '步态异常',
        message: '父亲的步幅对称性异常，可能与平衡能力下降相关。左膝摆动幅度比右膝小22%。',
        time: '2026-04-19 09:15',
        elderName: '父亲',
        level: 'high'
      },
      {
        id: 'alert003',
        type: '认知下降',
        message: '母亲的记忆配对游戏得分下降，完成时间比上周增加12%。',
        time: '2026-04-18 16:45',
        elderName: '母亲',
        level: 'medium'
      },
      {
        id: 'alert004',
        type: '步态异常',
        message: '父亲的步频偏低，可能与疲劳或身体不适有关。',
        time: '2026-04-17 10:20',
        elderName: '父亲',
        level: 'low'
      }
    ];
    this.setData({
      alerts: mockAlerts
    });
  },

  loadAlertSettings: function() {
    // 从本地存储加载预警设置
    const settings = wx.getStorageSync('alertSettings');
    if (settings) {
      this.setData({
        gaitAlert: settings.gaitAlert !== false,
        cognitionAlert: settings.cognitionAlert !== false,
        voiceAlert: settings.voiceAlert !== false
      });
    }
  },

  bindGaitAlertChange: function(e) {
    const value = e.detail.value;
    this.setData({ gaitAlert: value });
    this.saveAlertSettings();
  },

  bindCognitionAlertChange: function(e) {
    const value = e.detail.value;
    this.setData({ cognitionAlert: value });
    this.saveAlertSettings();
  },

  bindVoiceAlertChange: function(e) {
    const value = e.detail.value;
    this.setData({ voiceAlert: value });
    this.saveAlertSettings();
  },

  saveAlertSettings: function() {
    const settings = {
      gaitAlert: this.data.gaitAlert,
      cognitionAlert: this.data.cognitionAlert,
      voiceAlert: this.data.voiceAlert
    };
    wx.setStorageSync('alertSettings', settings);
  },

  onViewDetail: function(e) {
    const alertId = e.currentTarget.dataset.id;
    wx.showModal({
      title: '预警详情',
      content: '这里显示预警的详细信息和建议操作',
      confirmText: '知道了',
      showCancel: false
    });
  },

  onCallElder: function() {
    wx.showModal({
      title: '一键呼叫',
      content: '确定要呼叫父母吗？',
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
  }
});