/**
 * 虚拟共走伙伴 - WebSocket管理
 * 处理实时消息推送
 */

let socketTask = null;
let isConnected = false;
let reconnectTimer = null;
let messageListeners = [];

/**
 * WebSocket配置
 */
const WS_CONFIG = {
  url: 'ws://192.168.153.1:8000',
  reconnectInterval: 3000,
  maxReconnectAttempts: 5
};

/**
 * 连接到WebSocket服务器
 * @param {string} userId - 用户ID
 * @param {string} role - 角色类型 ('elder' | 'child')
 */
function connect(userId, role = 'child') {
  if (isConnected && socketTask) {
    console.log('WebSocket已连接');
    return;
  }

  const url = `${WS_CONFIG.url}/ws/companion/${role}/${userId}`;

  try {
    socketTask = wx.connectSocket({
      url,
      success: (res) => {
        console.log('WebSocket连接成功', res);
        isConnected = true;
        startHeartbeat();
      },
      fail: (err) => {
        console.error('WebSocket连接失败', err);
        handleReconnect(userId, role);
      }
    });

    // 监听消息
    socketTask.onMessage((res) => {
      try {
        const data = JSON.parse(res.data);
        console.log('收到WebSocket消息:', data);
        notifyListeners(data);
      } catch (error) {
        console.error('解析WebSocket消息失败', error);
      }
    });

    // 监听连接关闭
    socketTask.onClose((res) => {
      console.log('WebSocket连接关闭', res);
      isConnected = false;
      stopHeartbeat();
      handleReconnect(userId, role);
    });

    // 监听连接错误
    socketTask.onError((err) => {
      console.error('WebSocket连接错误', err);
      isConnected = false;
    });

  } catch (error) {
    console.error('创建WebSocket失败', error);
    handleReconnect(userId, role);
  }
}

/**
 * 断开WebSocket连接
 */
function disconnect() {
  if (socketTask) {
    stopHeartbeat();
    socketTask.close({
      success: (res) => {
        console.log('WebSocket断开成功', res);
        isConnected = false;
        socketTask = null;
      }
    });
  }

  if (reconnectTimer) {
    clearTimeout(reconnectTimer);
    reconnectTimer = null;
  }
}

/**
 * 发送消息
 * @param {object} data - 消息数据
 */
function send(data) {
  if (socketTask && isConnected) {
    socketTask.send({
      data: JSON.stringify(data),
      success: (res) => {
        console.log('WebSocket发送成功', res);
      },
      fail: (err) => {
        console.error('WebSocket发送失败', err);
      }
    });
  } else {
    console.warn('WebSocket未连接，无法发送消息');
  }
}

/**
 * 添加消息监听器
 * @param {function} listener - 监听函数
 */
function addMessageListener(listener) {
  if (typeof listener === 'function') {
    messageListeners.push(listener);
  }
}

/**
 * 移除消息监听器
 * @param {function} listener - 监听函数
 */
function removeMessageListener(listener) {
  const index = messageListeners.indexOf(listener);
  if (index > -1) {
    messageListeners.splice(index, 1);
  }
}

/**
 * 通知所有监听器
 * @param {object} data - 消息数据
 */
function notifyListeners(data) {
  messageListeners.forEach(listener => {
    try {
      listener(data);
    } catch (error) {
      console.error('执行消息监听器失败', error);
    }
  });
}

/**
 * 处理重连
 * @param {string} userId - 用户ID
 * @param {string} role - 角色类型
 */
function handleReconnect(userId, role) {
  if (reconnectTimer) {
    clearTimeout(reconnectTimer);
  }

  reconnectTimer = setTimeout(() => {
    console.log('尝试重新连接WebSocket...');
    connect(userId, role);
  }, WS_CONFIG.reconnectInterval);
}

/**
 * 启动心跳
 */
let heartbeatTimer = null;

function startHeartbeat() {
  stopHeartbeat();

  heartbeatTimer = setInterval(() => {
    if (isConnected) {
      send({ type: 'ping', timestamp: Date.now() });
    }
  }, 30000);
}

/**
 * 停止心跳
 */
function stopHeartbeat() {
  if (heartbeatTimer) {
    clearInterval(heartbeatTimer);
    heartbeatTimer = null;
  }
}

/**
 * 检查连接状态
 */
function checkConnection() {
  return isConnected;
}

/**
 * 导出模块
 */
module.exports = {
  connect,
  disconnect,
  send,
  addMessageListener,
  removeMessageListener,
  checkConnection
};