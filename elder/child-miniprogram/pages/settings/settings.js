Page({
  data: {
    userInfo: {
      name: '张三',
      phone: '13800138000'
    },
    elders: [
      {
        id: 'elder001',
        name: '父亲',
        age: 68
      },
      {
        id: 'elder002',
        name: '母亲',
        age: 65
      }
    ],
    notificationSettings: {
      alert: true,
      weekly: true,
      monthly: true
    }
  },

  onLoad: function() {
    this.loadUserData();
    this.loadNotificationSettings();
  },

  loadUserData: function() {
    const userInfo = wx.getStorageSync('userInfo');
    if (userInfo) {
      this.setData({
        userInfo: {
          name: userInfo.name || '张三',
          phone: userInfo.phone || '13800138000'
        },
        elders: userInfo.elders || []
      });
    }
  },

  loadNotificationSettings: function() {
    const settings = wx.getStorageSync('notificationSettings');
    if (settings) {
      this.setData({
        notificationSettings: {
          alert: settings.alert !== false,
          weekly: settings.weekly !== false,
          monthly: settings.monthly !== false
        }
      });
    }
  },

  bindAlertNotificationChange: function(e) {
    const value = e.detail.value;
    this.setData({ 'notificationSettings.alert': value });
    this.saveNotificationSettings();
  },

  bindWeeklyNotificationChange: function(e) {
    const value = e.detail.value;
    this.setData({ 'notificationSettings.weekly': value });
    this.saveNotificationSettings();
  },

  bindMonthlyNotificationChange: function(e) {
    const value = e.detail.value;
    this.setData({ 'notificationSettings.monthly': value });
    this.saveNotificationSettings();
  },

  saveNotificationSettings: function() {
    wx.setStorageSync('notificationSettings', this.data.notificationSettings);
  },

  logout: function() {
    wx.showModal({
      title: '退出登录',
      content: '确定要退出登录吗？',
      success: function(res) {
        if (res.confirm) {
          // 清除本地存储
          wx.removeStorageSync('userInfo');
          wx.removeStorageSync('alertSettings');
          wx.removeStorageSync('notificationSettings');
          // 跳转到登录页面
          console.log('退出登录');
        }
      }
    });
  }
});