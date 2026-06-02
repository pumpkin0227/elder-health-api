// 步数卡片组件
Component({
  properties: {
    // 老人姓名
    elderName: {
      type: String,
      value: '老人'
    },
    // 今日步数
    todaySteps: {
      type: Number,
      value: 0
    },
    // 每日目标
    dailyGoal: {
      type: Number,
      value: 3000
    },
    // 进度百分比
    progress: {
      type: Number,
      value: 0
    },
    // 是否达标
    achieved: {
      type: Boolean,
      value: false
    },
    // 当前角色名称
    characterName: {
      type: String,
      value: ''
    },
    // 当前角色emoji
    characterEmoji: {
      type: String,
      value: '🦆'
    },
    // 当前场景名称
    sceneName: {
      type: String,
      value: ''
    },
    // 日期
    date: {
      type: String,
      value: ''
    }
  },

  data: {
    // 计算后的进度
    calculatedProgress: 0
  },

  lifetimes: {
    attached() {
      // 设置当前日期
      const now = new Date();
      const dateStr = `${now.getMonth() + 1}月${now.getDate()}日`;
      this.setData({ date: dateStr });
    }
  },

  observers: {
    'todaySteps, dailyGoal': function(todaySteps, dailyGoal) {
      if (dailyGoal > 0) {
        const progress = Math.min(100, (todaySteps / dailyGoal) * 100);
        this.setData({ calculatedProgress: Math.round(progress) });
      }
    }
  },

  methods: {
    // 点击步数卡片
    onStepsClick() {
      this.triggerEvent('click', {
        todaySteps: this.data.todaySteps,
        achieved: this.data.achieved
      });
    }
  }
});
