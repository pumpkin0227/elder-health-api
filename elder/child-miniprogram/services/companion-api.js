/**
 * 虚拟共走伙伴 - API服务
 * 封装所有与虚拟共走伙伴功能相关的API调用
 */

// 配置
const API_BASE_URL = 'http://localhost:8000/api';

/**
 * API请求封装
 */
async function request(url, method = 'GET', data = null) {
  return new Promise((resolve, reject) => {
    const header = {
      'Content-Type': 'application/json'
    };

    const option = {
      url: `${API_BASE_URL}${url}`,
      method,
      header,
      timeout: 10000,
      success: (response) => {
        if (response.statusCode === 200) {
          resolve(response.data);
        } else {
          console.error('API请求失败:', response);
          reject(new Error(response.data?.detail || '请求失败'));
        }
      },
      fail: (error) => {
        console.error('API请求异常:', error);
        reject(error);
      }
    };

    if (data && method !== 'GET') {
      option.data = data;
    }

    wx.request(option);
  });
}

/**
 * 获取老人今日合走数据
 */
function getTodayData(childId, elderId) {
  return request(`/child/companion/today?child_id=${childId}&elder_id=${elderId}`);
}

/**
 * 获取周统计数据
 */
function getWeeklyStats(childId, elderId) {
  return request(`/child/companion/weekly/${elderId}?child_id=${childId}`);
}

/**
 * 获取解锁通知列表
 */
function getNotifications(childId, limit = 10, offset = 0) {
  return request(`/child/companion/notifications?child_id=${childId}&limit=${limit}&offset=${offset}`);
}

/**
 * 标记通知已读
 */
function markNotificationRead(notificationId) {
  return request(`/child/companion/notifications/${notificationId}/read`, 'PUT');
}

/**
 * 获取所有角色列表（带解锁状态）
 */
function getCharacters(userId) {
  return request(`/companion/characters?user_id=${userId}`);
}

/**
 * 获取所有场景列表（带解锁状态）
 */
function getScenes(userId) {
  return request(`/companion/scenes?user_id=${userId}`);
}

/**
 * 获取用户状态
 */
function getUserStatus(userId) {
  return request(`/companion/status/${userId}`);
}

/**
 * 更新步数
 */
function updateSteps(userId, steps) {
  return request('/companion/update-steps', 'POST', { user_id: userId, steps });
}

/**
 * 手动记录步数
 */
function manualRecord(userId, steps, duration = 0, character = 'duck', scene = 'living-room') {
  return request('/companion/manual-record', 'POST', {
    user_id: userId,
    steps,
    duration,
    character,
    scene
  });
}

/**
 * 选择角色
 */
function selectCharacter(userId, characterId) {
  return request('/companion/select-character', 'POST', {
    user_id: userId,
    character_id: characterId
  });
}

/**
 * 选择场景
 */
function selectScene(userId, sceneId) {
  return request('/companion/select-scene', 'POST', {
    user_id: userId,
    scene_id: sceneId
  });
}

/**
 * 设置每日目标
 */
function setDailyGoal(userId, goal) {
  return request('/companion/daily-goal', 'POST', {
    user_id: userId,
    goal
  });
}

/**
 * 同步数据
 */
function syncData(userId, todaySteps, totalSteps, currentCharacter, currentScene) {
  return request('/companion/sync', 'POST', {
    user_id: userId,
    today_steps: todaySteps,
    total_steps: totalSteps,
    current_character: currentCharacter,
    current_scene: currentScene
  });
}

/**
 * 获取周统计数据（老人端）
 */
function getWeeklyStatsElder(userId) {
  return request(`/companion/weekly-stats/${userId}`);
}

// 导出模块
module.exports = {
  getTodayData,
  getWeeklyStats,
  getNotifications,
  markNotificationRead,
  getCharacters,
  getScenes,
  getUserStatus,
  updateSteps,
  manualRecord,
  selectCharacter,
  selectScene,
  setDailyGoal,
  syncData,
  getWeeklyStatsElder
};