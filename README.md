<h3 align="left">
  <strong>中文</strong> | <a href="./README.en.md">English</a>
</h3>

# ZWB_SocketRocket

基于 [SocketRocket](https://github.com/facebookincubator/SocketRocket) 封装的 WebSocket 通用工具，支持心跳、断线重连、前后台处理。

## 特性

- 心跳保活，可配置间隔
- 断线自动重连，可配置次数（0 = 无限）
- 进入后台申请后台任务时间，保持心跳继续运行
- 回到前台自动检测并重连
- 单例 + 闭包回调，接入简单
- SocketRocket 只在 `ZWBWebSocketManager.swift` 内部引用，更换底层库只改这一个文件

## 安装

```ruby
pod 'SocketRocket', '0.7.1'
```

## 接入方式

将 `ZWBWebSocketManager.swift` 拖入项目，确保已 pod SocketRocket。

## 使用

```swift
let manager = ZWBWebSocketManager.shared

// 可选配置（connect 前设置）
manager.heartbeatInterval = 10   // 心跳间隔，默认 10s
manager.reconnectInterval = 3    // 重连间隔，默认 3s
manager.maxReconnectCount = 6    // 最大重连次数，0 = 无限，默认 6

// 绑定回调
manager.onConnect = {
    print("连接成功")
}
manager.onDisconnect = { error in
    print("断开：\(error?.localizedDescription ?? "正常关闭")")
}
manager.onMessage = { message in
    print("收到消息：\(message)")
}
manager.onStateChange = { state in
    // .disconnected / .connecting / .connected
}

// 连接
manager.connect(urlString: "ws://your-server.com/ws")

// 发送消息
manager.send(message: "{\"route\":\"login\"}")

// 断开（会触发重连）
manager.disconnect()

// 销毁（断开 + 清空所有回调，切换账户时使用）
manager.reset()
```

## 文件说明

| 文件 | 说明 |
|------|------|
| `ZWBWebSocketManager.swift` | 核心封装，心跳 / 重连 / 前后台处理 |
| `ViewController.swift` | Demo 页面，展示完整使用方式 |
