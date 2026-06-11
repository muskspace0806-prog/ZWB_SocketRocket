<h3 align="left">
  <a href="./README.md">中文</a> | <strong>English</strong>
</h3>

# ZWB_SocketRocket

A general-purpose WebSocket utility built on top of [SocketRocket](https://github.com/facebookincubator/SocketRocket). It supports heartbeat, reconnect, foreground/background handling, and simple closure-based callbacks.

## Features

- Configurable heartbeat interval.
- Automatic reconnect with configurable retry count, where `0` means unlimited retries.
- Background task handling to keep heartbeat alive for a limited time.
- Foreground detection and automatic reconnect.
- Singleton manager and closure callbacks for simple integration.
- SocketRocket usage is isolated inside `ZWBWebSocketManager.swift`, so replacing the underlying library only requires changing one file.

## Installation

```ruby
pod 'SocketRocket', '0.7.1'
```

## Integration

Drag `ZWBWebSocketManager.swift` into your project and make sure SocketRocket is installed through CocoaPods.

## Usage

```swift
let manager = ZWBWebSocketManager.shared

manager.heartbeatInterval = 10
manager.reconnectInterval = 3
manager.maxReconnectCount = 6

manager.onConnect = {
    print("connected")
}
manager.onDisconnect = { error in
    print("disconnected: \(error?.localizedDescription ?? "normal close")")
}
manager.onMessage = { message in
    print("message: \(message)")
}
manager.onStateChange = { state in
    // .disconnected / .connecting / .connected
}

manager.connect(urlString: "ws://your-server.com/ws")
manager.send(message: "{\"route\":\"login\"}")
manager.disconnect()
manager.reset()
```

## Files

| File | Description |
|------|-------------|
| `ZWBWebSocketManager.swift` | Core wrapper for heartbeat, reconnect, and foreground/background handling |
| `ViewController.swift` | Demo page showing complete usage |
