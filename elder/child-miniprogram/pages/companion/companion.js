Page({
  data: {
    currentDate: '',
    todaySteps: 0,
    totalSteps: 0,
    consecutiveDays: 0,
    dailyGoal: 3000,
    stepProgress: 0,
    currentCharacter: 'duck',
    currentCharacterName: '小黄鸭',
    currentCharacterEmoji: '🦆',
    characterStatus: '等待开始',
    currentScene: 'river',
    currentSceneName: '河边',
    currentSceneEmoji: '🌊',
    characters: [
      { id: 'duck', name: '小黄鸭', emoji: '🦆', unlockSteps: 0, unlocked: true },
      { id: 'panda', name: '熊猫', emoji: '🐼', unlockSteps: 3000, unlocked: false },
      { id: 'dog', name: '狗狗', emoji: '🐕', unlockSteps: 8000, unlocked: false },
      { id: 'rabbit', name: '小兔子', emoji: '🐰', unlockSteps: 12000, unlocked: false },
      { id: 'fox', name: '小狐狸', emoji: '🦊', unlockSteps: 16000, unlocked: false },
      { id: 'virtualPartner', name: '虚拟老伴', emoji: '👵', unlockSteps: 20000, unlocked: false }
    ],
    isLoading: false,
    apiBase: 'http://localhost:8001/api'
  },

  onLoad() {
    this.setData({ currentDate: this.getCurrentDate() });
    this.loadLocalData();
    this.checkDailyReset();
  },

  getCurrentDate() {
    const date = new Date();
    return `${date.getMonth() + 1}月${date.getDate()}日 星期${'日一二三四五六'[date.getDay()]}`;
  },

  loadLocalData() {
    const totalSteps = wx.getStorageSync('virtual_total_steps') || 0;
    const todaySteps = wx.getStorageSync('virtual_today_steps') || 0;
    const consecutiveDays = wx.getStorageSync('virtual_consecutive_days') || 0;
    const unlockedCharacters = wx.getStorageSync('virtual_unlocked_characters') || ['duck'];
    const currentCharacter = wx.getStorageSync('virtual_current_character') || 'duck';

    const characters = this.data.characters.map(c => ({
      ...c,
      unlocked: unlockedCharacters.includes(c.id)
    }));

    this.setData({
      totalSteps,
      todaySteps,
      consecutiveDays,
      characters,
      currentCharacter,
      stepProgress: Math.min(100, (todaySteps / this.data.dailyGoal) * 100)
    });

    this.updateCharacterDisplay();
  },

  saveLocalData() {
    wx.setStorageSync('virtual_total_steps', this.data.totalSteps);
    wx.setStorageSync('virtual_today_steps', this.data.todaySteps);
    wx.setStorageSync('virtual_consecutive_days', this.data.consecutiveDays);
    wx.setStorageSync('virtual_current_character', this.data.currentCharacter);
    
    const unlockedIds = this.data.characters.filter(c => c.unlocked).map(c => c.id);
    wx.setStorageSync('virtual_unlocked_characters', unlockedIds);
    wx.setStorageSync('virtual_last_date', new Date().toDateString());
    
    this.syncToBackend();
  },

  syncToBackend() {
    wx.request({
      url: this.data.apiBase + '/companion/sync',
      method: 'POST',
      data: {
        user_id: 'elder_001',
        today_steps: this.data.todaySteps,
        total_steps: this.data.totalSteps,
        consecutive_days: this.data.consecutiveDays,
        current_character: this.data.currentCharacter,
        current_scene: this.data.currentScene
      },
      success: (res) => {
        console.log('同步成功', res.data);
      },
      fail: (err) => {
        console.error('同步失败', err);
      }
    });
  },

  checkDailyReset() {
    const today = new Date().toDateString();
    const lastDate = wx.getStorageSync('virtual_last_date');
    
    if (lastDate && lastDate !== today) {
      if (this.data.todaySteps >= this.data.dailyGoal) {
        this.setData({ consecutiveDays: this.data.consecutiveDays + 1 });
      } else {
        this.setData({ consecutiveDays: 0 });
      }
      
      this.setData({
        todaySteps: 0,
        stepProgress: 0
      });
      
      this.saveLocalData();
    }
  },

  onStartWalk() {
    console.log('用户点击了刷新步数按钮');
    const that = this;
    
    wx.login({
      success: function(loginRes) {
        const code = loginRes.code;
        that.tryGetWeRunData(code, 0);
      },
      fail: function() {
        wx.showToast({ title: '登录失败', icon: 'none' });
      }
    });
  },
  
  tryGetWeRunData(code, attempt) {
    const that = this;
    console.log('尝试获取微信运动数据，第', attempt + 1, '次');
    
    wx.getWeRunData({
      success: function(werunRes) {
        console.log('wx.getWeRunData 成功');
        that.setData({ isLoading: true });
        
        wx.request({
          url: that.data.apiBase + '/werun/decrypt',
          method: 'POST',
          data: {
            encrypted_data: werunRes.encryptedData,
            iv: werunRes.iv,
            code: code
          },
          success: function(res) {
            console.log('后端返回:', res.data);
            if (res.data.success && res.data.steps !== undefined) {
              that.updateStepsFromRealData(res.data.steps);
            } else {
              wx.showToast({ title: res.data.message || '获取步数失败', icon: 'none' });
            }
          },
          fail: function(err) {
            console.error('后端请求失败:', err);
            wx.showToast({ title: '网络错误', icon: 'none' });
          },
          complete: function() {
            that.setData({ isLoading: false });
          }
        });
      },
      fail: function(werunErr) {
        console.error('wx.getWeRunData 失败:', werunErr.errMsg);
        
        if (werunErr.errMsg && (werunErr.errMsg.includes('cancel') || werunErr.errMsg.includes('auth deny'))) {
          if (attempt < 1) {
            wx.showModal({
              title: '需要授权',
              content: '请在小程序设置中开启微信运动权限，以便获取您的步数数据',
              confirmText: '去设置',
              cancelText: '稍后',
              success: function(modalRes) {
                if (modalRes.confirm) {
                  wx.openSetting({
                    success: function(settingRes) {
                      const hasAuth = settingRes.authSetting && settingRes.authSetting['scope.werun'];
                      if (hasAuth) {
                        wx.showToast({ title: '授权成功', icon: 'success' });
                        setTimeout(function() {
                          that.tryGetWeRunData(code, attempt + 1);
                        }, 1000);
                      } else {
                        wx.showToast({ title: '未开启微信运动权限', icon: 'none' });
                      }
                    },
                    fail: function() {
                      wx.showToast({ title: '打开设置失败', icon: 'none' });
                    }
                  });
                }
              }
            });
          } else {
            wx.showToast({ title: '授权失败，无法获取步数', icon: 'none' });
          }
        } else if (werunErr.errMsg && werunErr.errMsg.includes('not enabled')) {
          wx.showModal({
            title: '提示',
            content: '请先在微信中搜索「微信运动」并启用该功能',
            confirmText: '知道了',
            showCancel: false
          });
        } else {
          wx.showToast({ title: '获取步数失败: ' + (werunErr.errMsg || '未知错误'), icon: 'none' });
        }
      }
    });
  },

  fetchWeRunData() {
    const that = this;
    console.log('开始获取微信运动数据');
    that.setData({ isLoading: true });

    wx.login({
      success: function(loginRes) {
        console.log('wx.login 成功:', loginRes.code);
        const code = loginRes.code;
        
        wx.getWeRunData({
          success: function(werunRes) {
            console.log('wx.getWeRunData 成功');
            
            wx.request({
              url: that.data.apiBase + '/werun/decrypt',
              method: 'POST',
              data: {
                encrypted_data: werunRes.encryptedData,
                iv: werunRes.iv,
                code: code
              },
              success: function(res) {
                console.log('后端返回:', res.data);
                if (res.data.success && res.data.steps !== undefined) {
                  that.updateStepsFromRealData(res.data.steps);
                } else {
                  wx.showToast({ title: res.data.message || '获取步数失败', icon: 'none' });
                }
              },
              fail: function(err) {
                console.error('后端请求失败:', err);
                wx.showToast({ title: '网络错误，请检查后端服务', icon: 'none' });
              },
              complete: function() {
                that.setData({ isLoading: false });
              }
            });
          },
          fail: function(werunErr) {
            console.error('wx.getWeRunData 失败:', werunErr);
            that.setData({ isLoading: false });
            
            if (werunErr.errMsg && werunErr.errMsg.includes('cancel')) {
              wx.showModal({
                title: '授权取消',
                content: '请先授权微信运动权限，才能获取步数数据',
                confirmText: '去授权',
                success: function(res) {
                  if (res.confirm) {
                    wx.openSetting({
                      success: function(settingRes) {
                        if (settingRes.authSetting && settingRes.authSetting['scope.werun']) {
                          wx.showToast({ title: '授权成功', icon: 'success' });
                          setTimeout(function() {
                            that.fetchWeRunData();
                          }, 1000);
                        } else {
                          wx.showToast({ title: '未开启微信运动权限', icon: 'none' });
                        }
                      }
                    });
                  }
                }
              });
            } else if (werunErr.errMsg && werunErr.errMsg.includes('not enabled')) {
              wx.showModal({
                title: '提示',
                content: '请先在微信中搜索「微信运动」并启用该功能',
                confirmText: '知道了',
                showCancel: false
              });
            } else if (werunErr.errMsg && werunErr.errMsg.includes('auth deny')) {
              wx.showModal({
                title: '授权失败',
                content: '请在小程序设置中开启微信运动权限',
                confirmText: '去设置',
                success: function(res) {
                  if (res.confirm) {
                    wx.openSetting();
                  }
                }
              });
            } else if (werunErr.errMsg && werunErr.errMsg.includes('user not exist')) {
              wx.showModal({
                title: '提示',
                content: '请先在微信中搜索「微信运动」并启用该功能',
                confirmText: '知道了',
                showCancel: false
              });
            } else {
              wx.showToast({ title: '获取步数失败: ' + (werunErr.errMsg || '未知错误'), icon: 'none' });
            }
          }
        });
      },
      fail: function(loginErr) {
        console.error('wx.login 失败:', loginErr);
        that.setData({ isLoading: false });
        wx.showToast({ title: '登录失败，请重试', icon: 'none' });
      }
    });
  },

  updateStepsFromRealData(realSteps) {
    const oldSteps = this.data.todaySteps;
    const increment = Math.max(0, realSteps - oldSteps);
    
    if (increment === 0) {
      wx.showToast({ title: `今日步数 ${realSteps} 步`, icon: 'none' });
      return;
    }
    
    const newTotal = this.data.totalSteps + increment;
    const progress = Math.min(100, (realSteps / this.data.dailyGoal) * 100);
    
    this.setData({
      todaySteps: realSteps,
      totalSteps: newTotal,
      stepProgress: progress
    });
    
    if (realSteps >= this.data.dailyGoal && oldSteps < this.data.dailyGoal) {
      wx.showToast({ title: '🎉 完成今日目标！', icon: 'success' });
    }
    
    this.checkUnlocks();
    this.saveLocalData();
  },

  checkUnlocks() {
    const total = this.data.totalSteps;
    let hasNewUnlock = false;
    const characters = this.data.characters.map(c => {
      if (!c.unlocked && total >= c.unlockSteps) {
        hasNewUnlock = true;
        wx.showModal({
          title: '🎉 解锁新伙伴',
          content: `恭喜解锁【${c.name}】！`,
          showCancel: false
        });
        return { ...c, unlocked: true };
      }
      return c;
    });
    
    if (hasNewUnlock) {
      this.setData({ characters });
      this.saveLocalData();
    }
  },

  onSelectCharacter(e) {
    const id = e.currentTarget.dataset.id;
    const character = this.data.characters.find(c => c.id === id);
    
    if (character.unlocked) {
      this.setData({
        currentCharacter: id,
        currentCharacterName: character.name,
        currentCharacterEmoji: character.emoji
      });
      this.saveLocalData();
      wx.showToast({ title: `已切换为${character.name}`, icon: 'none' });
    } else {
      wx.showToast({ title: `还需${character.unlockSteps - this.data.totalSteps}步解锁`, icon: 'none' });
    }
  },

  updateCharacterDisplay() {
    const char = this.data.characters.find(c => c.id === this.data.currentCharacter);
    if (char) {
      this.setData({
        currentCharacterName: char.name,
        currentCharacterEmoji: char.emoji
      });
    }
  },

  onCharacterTap() {
    wx.showToast({ title: '加油！继续散步~', icon: 'none' });
  }
});