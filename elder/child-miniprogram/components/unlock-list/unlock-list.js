// 解锁通知列表组件
import { markNotificationRead } from '../../services/companion-api.js';

Component({
  properties: {
    // 通知列表
    notifications: {
      type: Array,
      value: []
    },
    // 未读数量
    unreadCount: {
      type: Number,
      value: 0
    }
  },

  data: {},

  methods: {
    // 点击通知
    async onNotificationClick(e) {
      const notificationId = e.currentTarget.dataset.id;
      const notification = this.data.notifications.find(n => n.id === notificationId);

      if (notification && !notification.read) {
        try {
          await markNotificationRead(notificationId);
          
          // 更新本地状态
          const updatedNotifications = this.data.notifications.map(n => {
            if (n.id === notificationId) {
              return { ...n, read: true };
            }
            return n;
          });

          const newUnreadCount = this.data.unreadCount - 1;

          this.setData({
            notifications: updatedNotifications,
            unreadCount: Math.max(0, newUnreadCount)
          });

          this.triggerEvent('notificationread', {
            notificationId,
            notification
          });
        } catch (error) {
          console.error('标记已读失败', error);
          wx.showToast({
            title: '操作失败',
            icon: 'none'
          });
        }
      }
    }
  }
});
