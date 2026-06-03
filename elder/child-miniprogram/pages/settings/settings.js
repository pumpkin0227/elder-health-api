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
        age: 68,
        isDefault: true
      },
      {
        id: 'elder002',
        name: '母亲',
        age: 65,
        isDefault: false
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

  onEditElder: function(e) {
    const index = e.currentTarget.dataset.index;
    const elder = this.data.elders[index];
    wx.showModal({
      title: '编辑老人信息',
      content: `姓名：${elder.name}\n年龄：${elder.age}岁`,
      confirmText: '编辑',
      cancelText: '取消',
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

  onSetDefault: function(e) {
    const index = e.currentTarget.dataset.index;
    const elders = this.data.elders.map((elder, i) => ({
      ...elder,
      isDefault: i === index
    }));
    this.setData({ elders });
    wx.showToast({
      title: '已设为默认守护人',
      icon: 'success'
    });
  },

  onAddElder: function() {
    wx.showModal({
      title: '添加老人',
      content: '请输入老人信息',
      confirmText: '添加',
      cancelText: '取消',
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

  onFeedback: function() {
    wx.showModal({
      title: '一键反馈',
      content: '感谢您的反馈！请描述您遇到的问题或建议。',
      editable: true,
      confirmText: '提交',
      cancelText: '取消',
      success: (res) => {
        if (res.confirm) {
          wx.showToast({
            title: '反馈已提交',
            icon: 'success'
          });
        }
      }
    });
  },

  onPrivacyPolicy: function() {
    wx.showModal({
      title: '隐私政策',
      content: '我们非常重视您的隐私保护...',
      confirmText: '知道了',
      showCancel: false
    });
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