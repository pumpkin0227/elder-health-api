Page({
  data: {
    elders: [],
    currentElderIndex: 0,
    currentElder: {},
    gaitStatus: '正常',
    cognitionStatus: '正常',
    voiceStatus: '警告',
    alerts: []
  },

  onLoad: function() {
    this.loadUserData();
    this.updateElderData();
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
    }
  },

  // 根据当前老人更新数据
  updateElderData: function() {
    const currentElder = this.data.currentElder;
    if (!currentElder || !currentElder.name) return;
    
    // 更新健康状态
    this.updateHealthStatus(currentElder.name);
    // 更新预警数据
    this.loadAlerts(currentElder.name);
  },

  // 更新健康状态
  updateHealthStatus: function(elderName) {
    let gaitStatus, cognitionStatus, voiceStatus;
    
    if (elderName === '母亲') {
      // 母亲的健康状态
      gaitStatus = '正常';
      cognitionStatus = '正常';
      voiceStatus = '警告';
    } else if (elderName === '父亲') {
      // 父亲的健康状态
      gaitStatus = '警告';
      cognitionStatus = '正常';
      voiceStatus = '正常';
    } else {
      // 默认健康状态
      gaitStatus = '正常';
      cognitionStatus = '正常';
      voiceStatus = '正常';
    }
    
    this.setData({
      gaitStatus: gaitStatus,
      cognitionStatus: cognitionStatus,
      voiceStatus: voiceStatus
    });
  },

  loadAlerts: function(elderName) {
    // 模拟预警数据
    const allAlerts = [
      {
        id: 'alert001',
        type: '语音异常',
        message: '母亲的语音逻辑得分连续3天下降，建议关注',
        time: '2026-04-20 14:30',
        elderName: '母亲'
      },
      {
        id: 'alert002',
        type: '步态异常',
        message: '父亲的步幅对称性异常，可能与平衡能力下降相关',
        time: '2026-04-19 09:15',
        elderName: '父亲'
      },
      {
        id: 'alert003',
        type: '认知下降',
        message: '母亲的记忆配对游戏得分下降，完成时间比上周增加12%',
        time: '2026-04-18 16:45',
        elderName: '母亲'
      },
      {
        id: 'alert004',
        type: '步态异常',
        message: '父亲的步频偏低，可能与疲劳或身体不适有关',
        time: '2026-04-17 10:20',
        elderName: '父亲'
      }
    ];
    
    // 根据当前老人过滤预警数据
    const filteredAlerts = allAlerts.filter(alert => alert.elderName === elderName);
    
    this.setData({
      alerts: filteredAlerts
    });
  },

  bindElderChange: function(e) {
    const index = e.detail.value;
    const userInfo = wx.getStorageSync('userInfo');
    this.setData({
      currentElderIndex: index,
      currentElder: userInfo.elders[index]
    });
    // 切换老人后更新数据
    this.updateElderData();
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
  }
});