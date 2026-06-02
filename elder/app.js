App({
  onLaunch: function() {
    // 小程序启动时执行
    console.log('小程序启动');
    this.initUserData();
  },
  
  onShow: function() {
    // 小程序显示时执行
    console.log('小程序显示');
  },
  
  onHide: function() {
    // 小程序隐藏时执行
    console.log('小程序隐藏');
  },
  
  initUserData: function() {
    // 初始化用户数据
    const userInfo = wx.getStorageSync('userInfo');
    if (!userInfo) {
      // 模拟用户数据
      const mockUserInfo = {
        id: 'user123',
        name: '张三',
        phone: '13800138000',
        elders: [
          {
            id: 'elder001',
            name: '父亲',
            age: 68,
            avatar: '',
            isDefault: true
          },
          {
            id: 'elder002',
            name: '母亲',
            age: 65,
            avatar: '',
            isDefault: false
          }
        ]
      };
      wx.setStorageSync('userInfo', mockUserInfo);
    }
  },
  
  globalData: {
    userInfo: null,
    currentElder: null
  }
});