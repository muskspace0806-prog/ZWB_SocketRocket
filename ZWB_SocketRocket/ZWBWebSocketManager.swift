//
//  ZWBWebSocketManager.swift
//  ZWB_SocketRocket
//
//  WebSocket 通用封装：心跳 + 断线重连 + 前后台处理
//  SocketRocket 只在本文件中被引用，更换底层库只需修改本文件
//

import UIKit
import SocketRocket

// MARK: - 连接状态
enum ZWBSocketState {
    case disconnected
    case connecting
    case connected
}

// MARK: - Manager
class ZWBWebSocketManager: NSObject {

    static let shared = ZWBWebSocketManager()

    // MARK: - 配置项

    /// 心跳间隔，默认 10s
    var heartbeatInterval: TimeInterval = 10

    /// 重连间隔，默认 3s
    var reconnectInterval: TimeInterval = 3

    /// 最大重连次数，默认 6 次；设为 0 表示无限重连
    var maxReconnectCount: Int = 6

    // MARK: - 闭包回调

    /// 连接成功
    var onConnect: (() -> Void)?

    /// 连接断开，error 为 nil 表示正常关闭
    var onDisconnect: ((Error?) -> Void)?

    /// 收到服务端消息
    var onMessage: ((String) -> Void)?

    /// 连接状态变化
    var onStateChange: ((ZWBSocketState) -> Void)?

    // MARK: - 私有属性

    private var webSocket: SRWebSocket?
    private var urlString: String = ""
    private var heartbeatTimer: Timer?
    private var reconnectTimer: Timer?
    private var reconnectCount: Int = 0
    private var isManualClose: Bool = false
    private var backgroundTaskID: UIBackgroundTaskIdentifier = .invalid

    private(set) var state: ZWBSocketState = .disconnected {
        didSet { onStateChange?(state) }
    }

    // MARK: - Init

    private override init() {
        super.init()
        addAppLifecycleObservers()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - 公开方法

    /// 发起连接
    func connect(urlString: String) {
        self.urlString = urlString
        isManualClose = false
        reconnectCount = 0
        openSocket()
    }

    /// 主动断开，不触发重连
    func disconnect() {
        isManualClose = true
        closeSocket(reconnect: false)
    }

    /// 重置：断开连接并清空所有回调和配置，切换账户时调用
    func reset() {
        disconnect()
        urlString = ""
        reconnectCount = 0
        onConnect = nil
        onDisconnect = nil
        onMessage = nil
        onStateChange = nil
    }

    /// 发送文本消息，未连接时返回 false
    @discardableResult
    func send(message: String) -> Bool {
        guard state == .connected, let socket = webSocket else { return false }
        socket.send(message)
        return true
    }

    // MARK: - 私有：Socket 开关

    private func openSocket() {
        guard let url = URL(string: urlString) else {
            log("❌ 无效的 URL: \(urlString)")
            return
        }
        closeSocket(reconnect: false)
        state = .connecting
        log("🔌 正在连接: \(urlString)")
        let socket = SRWebSocket(url: url)
        socket.delegate = self
        socket.open()
        webSocket = socket
    }

    private func closeSocket(reconnect: Bool = true) {
        stopHeartbeat()
        if !reconnect { stopReconnect() }
        webSocket?.delegate = nil
        webSocket?.close()
        webSocket = nil
        if !reconnect { state = .disconnected }
    }

    // MARK: - 心跳

    private func startHeartbeat() {
        stopHeartbeat()
        heartbeatTimer = Timer.scheduledTimer(withTimeInterval: heartbeatInterval, repeats: true) { [weak self] _ in
            self?.sendHeartbeat()
        }
    }

    private func stopHeartbeat() {
        heartbeatTimer?.invalidate()
        heartbeatTimer = nil
    }

    private func sendHeartbeat() {
        guard send(message: "ping") else { return }
        log("💓 心跳发送")
    }

    // MARK: - 断线重连

    private func startReconnect() {
        guard !isManualClose else { return }
        if maxReconnectCount > 0, reconnectCount >= maxReconnectCount {
            log("🚫 已达最大重连次数 \(maxReconnectCount)，停止重连")
            return
        }
        stopReconnect()
        reconnectCount += 1
        log("🔄 第 \(reconnectCount) 次重连，\(reconnectInterval)s 后发起...")
        reconnectTimer = Timer.scheduledTimer(withTimeInterval: reconnectInterval, repeats: false) { [weak self] _ in
            self?.openSocket()
        }
    }

    private func stopReconnect() {
        reconnectTimer?.invalidate()
        reconnectTimer = nil
    }

    // MARK: - 前后台

    private func addAppLifecycleObservers() {
        NotificationCenter.default.addObserver(self,
            selector: #selector(appDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(self,
            selector: #selector(appWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification, object: nil)
    }

    @objc private func appDidEnterBackground() {
        log("📱 进入后台，申请后台任务保持心跳")
        startBackgroundTask()
    }

    @objc private func appWillEnterForeground() {
        log("📱 回到前台")
        endBackgroundTask()
        if state != .connected, !isManualClose {
            openSocket()
        }
    }

    private func startBackgroundTask() {
        endBackgroundTask()
        backgroundTaskID = UIApplication.shared.beginBackgroundTask(withName: "ZWBSocketHeartbeat") { [weak self] in
            self?.log("⚠️ 后台时间即将耗尽，结束后台任务")
            self?.endBackgroundTask()
        }
    }

    private func endBackgroundTask() {
        guard backgroundTaskID != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundTaskID)
        backgroundTaskID = .invalid
    }

    // MARK: - 日志

    private func log(_ msg: String) {
        let time = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        let line = "[\(time)] \(msg)"
        print(line)
        DispatchQueue.main.async { self.onMessage?("LOG: \(line)") }
    }
}

// MARK: - SRWebSocketDelegate
extension ZWBWebSocketManager: SRWebSocketDelegate {

    func webSocketDidOpen(_ webSocket: SRWebSocket) {
        log("✅ 连接成功")
        state = .connected
        reconnectCount = 0
        startHeartbeat()
        DispatchQueue.main.async { self.onConnect?() }
    }

    func webSocket(_ webSocket: SRWebSocket, didFailWithError error: Error) {
        log("❌ 连接失败: \(error.localizedDescription)")
        state = .disconnected
        stopHeartbeat()
        DispatchQueue.main.async { self.onDisconnect?(error) }
        startReconnect()
    }

    func webSocket(_ webSocket: SRWebSocket, didCloseWithCode code: Int, reason: String?, wasClean: Bool) {
        log("🔴 连接关闭 code:\(code) reason:\(reason ?? "-")")
        state = .disconnected
        stopHeartbeat()
        DispatchQueue.main.async { self.onDisconnect?(nil) }
        if !isManualClose { startReconnect() }
    }

    func webSocket(_ webSocket: SRWebSocket, didReceiveMessageWith string: String) {
        log("📩 收到消息: \(string)")
        DispatchQueue.main.async { self.onMessage?(string) }
    }

    func webSocket(_ webSocket: SRWebSocket, didReceiveMessageWith data: Data) {
        let str = String(data: data, encoding: .utf8) ?? "(binary data)"
        log("📩 收到消息(data): \(str)")
        DispatchQueue.main.async { self.onMessage?(str) }
    }
}
