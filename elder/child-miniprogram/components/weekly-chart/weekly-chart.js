// 周趋势图组件
Component({
  properties: {
    // 周统计数据
    weeklyData: {
      type: Object,
      value: {
        daily_records: [],
        summary: {
          total_steps: 0,
          avg_steps: 0,
          achieved_days: 0,
          total_days: 7
        }
      }
    },
    // 每日目标
    dailyGoal: {
      type: Number,
      value: 3000
    }
  },

  data: {
    dailyRecords: [],
    totalSteps: 0,
    avgSteps: 0,
    achievedDays: 0,
    totalDays: 7
  },

  observers: {
    'weeklyData, dailyGoal': function(weeklyData, dailyGoal) {
      this.processData(weeklyData, dailyGoal);
    }
  },

  lifetimes: {
    attached() {
      // 初始化时如果有数据就处理
      if (this.data.weeklyData) {
        this.processData(this.data.weeklyData, this.data.dailyGoal);
      }
    }
  },

  methods: {
    // 处理数据
    processData(weeklyData, dailyGoal) {
      if (!weeklyData || !weeklyData.daily_records) {
        return;
      }

      const dailyRecords = weeklyData.daily_records.map(record => {
        const height = this.calculateBarHeight(record.steps, dailyGoal);
        return {
          ...record,
          height
        };
      });

      const summary = weeklyData.summary || {};

      this.setData({
        dailyRecords,
        totalSteps: summary.total_steps || 0,
        avgSteps: summary.avg_steps || 0,
        achievedDays: summary.achieved_days || 0,
        totalDays: summary.total_days || 7
      });
    },

    // 计算柱状图高度
    calculateBarHeight(steps, dailyGoal) {
      const maxHeight = 200; // 最大高度
      const minHeight = 10;  // 最小高度

      if (dailyGoal <= 0) {
        return minHeight;
      }

      const ratio = steps / dailyGoal;
      const height = Math.max(minHeight, Math.min(maxHeight, ratio * maxHeight));

      return height;
    }
  }
});
