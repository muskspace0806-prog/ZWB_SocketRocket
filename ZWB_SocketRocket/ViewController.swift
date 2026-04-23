//
//  ViewController.swift
//  ZWB_SocketRocket
//
//  ZWBWebSocketManager 使用示例页面
//

import UIKit

class ViewController: UIViewController {

    // MARK: - UI 控件

    /// socket 地址输入框
    private let urlTextField: UITextField = {
        let tf = UITextField()
        tf.placeholder = "ws://your-server.com/ws"
        tf.text = "ws://gimme.im.wooyavip.com"
        tf.borderStyle = .roundedRect
        tf.font = .systemFont(ofSize: 14)
        tf.autocapitalizationType = .none
        tf.autocorrectionType = .no
        tf.clearButtonMode = .whileEditing
        return tf
    }()

    /// 端口号输入框
    private let portTextField: UITextField = {
        let tf = UITextField()
        tf.placeholder = "端口号（可选，如 8080）"
        tf.borderStyle = .roundedRect
        tf.font = .systemFont(ofSize: 14)
        tf.keyboardType = .numberPad
        return tf
    }()

    /// 连接按钮（连接成功后变为"断开连接"）
    private let connectButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle("socket登录", for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        btn.backgroundColor = .systemBlue
        btn.setTitleColor(.white, for: .normal)
        btn.layer.cornerRadius = 8
        return btn
    }()

    /// 终止连接按钮（主动断开，不触发重连）
    private let stopButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle("终止连接", for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        btn.backgroundColor = .systemGray
        btn.setTitleColor(.white, for: .normal)
        btn.layer.cornerRadius = 8
        btn.isEnabled = false
        return btn
    }()

    /// 发送消息按钮
    private let sendButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle("发送信息", for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        btn.backgroundColor = .systemGreen
        btn.setTitleColor(.white, for: .normal)
        btn.layer.cornerRadius = 8
        return btn
    }()

    /// 销毁 Socket 按钮（reset，清空所有状态和回调）
    private let resetButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle("销毁Socket", for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        btn.backgroundColor = .systemPurple
        btn.setTitleColor(.white, for: .normal)
        btn.layer.cornerRadius = 8
        return btn
    }()
    private let statusLabel: UILabel = {
        let lbl = UILabel()
        lbl.text = "● 未连接"
        lbl.textColor = .systemGray
        lbl.font = .systemFont(ofSize: 13)
        return lbl
    }()

    /// 发送内容输入框
    private let sendInputField: UITextField = {
        let tf = UITextField()
        tf.placeholder = "输入要发送的消息"
        tf.text = """
        {"id":1,"req_data":{"ticket":"5083e5b1d8c6ad9c8f6662fc2c362c04","uid":1219,"appVersion":"1.2.0","appCode":"26.2.1","page_name":2},"route":"login","timeFlag":1776931215327}
        """
        tf.borderStyle = .roundedRect
        tf.font = .systemFont(ofSize: 14)
        tf.returnKeyType = .send
        return tf
    }()

    /// 日志打印框
    private let logTextView: UITextView = {
        let tv = UITextView()
        tv.isEditable = false
        tv.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        tv.backgroundColor = UIColor(white: 0.05, alpha: 1)
        tv.textColor = .systemGreen
        tv.layer.borderColor = UIColor.systemRed.cgColor
        tv.layer.borderWidth = 2
        tv.layer.cornerRadius = 8
        tv.text = "日志打印框\n"
        return tv
    }()

    /// 清空日志按钮
    private let clearLogButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle("清空日志", for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 13)
        return btn
    }()

    // MARK: - 生命周期

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "ZWB SocketRocket Demo"
        view.backgroundColor = .systemBackground
        setupUI()
        setupActions()
        setupSocketCallbacks()
    }

    // MARK: - 布局

    private func setupUI() {
        let urlLabel = makeLabel("socket地址：")
        let portLabel = makeLabel("端口号：")

        [urlLabel, urlTextField, portLabel, portTextField,
         connectButton, stopButton, sendButton, statusLabel,
         resetButton, sendInputField, logTextView, clearLogButton].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }

        let margin: CGFloat = 20
        let btnH: CGFloat = 44

        NSLayoutConstraint.activate([
            // socket 地址
            urlLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            urlLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: margin),

            urlTextField.topAnchor.constraint(equalTo: urlLabel.bottomAnchor, constant: 6),
            urlTextField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: margin),
            urlTextField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -margin),
            urlTextField.heightAnchor.constraint(equalToConstant: 40),

            // 端口号
            portLabel.topAnchor.constraint(equalTo: urlTextField.bottomAnchor, constant: 14),
            portLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: margin),

            portTextField.topAnchor.constraint(equalTo: portLabel.bottomAnchor, constant: 6),
            portTextField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: margin),
            portTextField.widthAnchor.constraint(equalToConstant: 160),
            portTextField.heightAnchor.constraint(equalToConstant: 40),

            // 状态标签
            statusLabel.centerYAnchor.constraint(equalTo: portTextField.centerYAnchor),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -margin),

            // 第一行按钮：socket登录 + 停止连接 + 发送信息（三等分）
            connectButton.topAnchor.constraint(equalTo: portTextField.bottomAnchor, constant: 20),
            connectButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: margin),
            connectButton.heightAnchor.constraint(equalToConstant: btnH),

            stopButton.centerYAnchor.constraint(equalTo: connectButton.centerYAnchor),
            stopButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stopButton.widthAnchor.constraint(equalTo: connectButton.widthAnchor),
            stopButton.heightAnchor.constraint(equalToConstant: btnH),

            sendButton.centerYAnchor.constraint(equalTo: connectButton.centerYAnchor),
            sendButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -margin),
            sendButton.widthAnchor.constraint(equalTo: connectButton.widthAnchor),
            sendButton.heightAnchor.constraint(equalToConstant: btnH),

            // connectButton 宽度 = (屏幕 - 2*margin - 2*间距8) / 3
            connectButton.trailingAnchor.constraint(equalTo: stopButton.leadingAnchor, constant: -8),
            stopButton.trailingAnchor.constraint(equalTo: sendButton.leadingAnchor, constant: -8),

            // 第二行：销毁Socket（全宽）
            resetButton.topAnchor.constraint(equalTo: connectButton.bottomAnchor, constant: 10),
            resetButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: margin),
            resetButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -margin),
            resetButton.heightAnchor.constraint(equalToConstant: btnH),

            // 发送输入框
            sendInputField.topAnchor.constraint(equalTo: resetButton.bottomAnchor, constant: 14),
            sendInputField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: margin),
            sendInputField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -margin),
            sendInputField.heightAnchor.constraint(equalToConstant: 40),

            // 清空按钮
            clearLogButton.topAnchor.constraint(equalTo: sendInputField.bottomAnchor, constant: 10),
            clearLogButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -margin),

            // 日志框
            logTextView.topAnchor.constraint(equalTo: clearLogButton.bottomAnchor, constant: 4),
            logTextView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: margin),
            logTextView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -margin),
            logTextView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
        ])
    }

    /// 创建标题标签
    private func makeLabel(_ text: String) -> UILabel {
        let lbl = UILabel()
        lbl.text = text
        lbl.font = .systemFont(ofSize: 15, weight: .medium)
        return lbl
    }

    // MARK: - Socket 闭包绑定

    private func setupSocketCallbacks() {
        let manager = ZWBWebSocketManager.shared

        manager.onConnect = { [weak self] in
            self?.appendLog("✅ WebSocket 连接成功")
        }

        manager.onDisconnect = { [weak self] error in
            if let err = error {
                self?.appendLog("❌ 断开: \(err.localizedDescription)")
            } else {
                self?.appendLog("🔴 连接已关闭")
            }
        }

        manager.onMessage = { [weak self] message in
            self?.appendLog(message)
        }

        manager.onStateChange = { [weak self] state in
            self?.updateStatusLabel(state)
            self?.updateConnectButton(state)
        }
    }

    // MARK: - 事件绑定

    private func setupActions() {
        connectButton.addTarget(self, action: #selector(connectTapped), for: .touchUpInside)
        stopButton.addTarget(self, action: #selector(stopTapped), for: .touchUpInside)
        sendButton.addTarget(self, action: #selector(sendTapped), for: .touchUpInside)
        resetButton.addTarget(self, action: #selector(resetTapped), for: .touchUpInside)
        clearLogButton.addTarget(self, action: #selector(clearLog), for: .touchUpInside)
        sendInputField.delegate = self

        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }

    // MARK: - 按钮事件

    /// socket登录 / 断开连接（断开后会自动重连）
    @objc private func connectTapped() {
        let manager = ZWBWebSocketManager.shared
        if manager.state == .connected {
            manager.disconnect()
        } else {
            guard let urlStr = buildURL() else { return }
            manager.connect(urlString: urlStr)
        }
    }

    /// 终止连接（主动断开，不触发重连）
    @objc private func stopTapped() {
        ZWBWebSocketManager.shared.disconnect()
        appendLog("🛑 已主动终止连接")
    }

    /// 销毁 Socket（断开 + 清空所有回调和配置，切换账户时使用）
    @objc private func resetTapped() {
        ZWBWebSocketManager.shared.reset()
        // reset 会清空闭包，重新绑定保证页面回调正常
        setupSocketCallbacks()
        appendLog("🗑️ Socket 已销毁，回调已重置")
    }

    /// 发送消息
    @objc private func sendTapped() {
        let msg = sendInputField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let text = msg.isEmpty ? "Hello ZWB WebSocket ~" : msg
        let success = ZWBWebSocketManager.shared.send(message: text)
        if !success { appendLog("⚠️ 未连接，无法发送") }
    }

    /// 清空日志
    @objc private func clearLog() {
        logTextView.text = ""
    }

    /// 收起键盘
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

    // MARK: - 辅助方法

    /// 拼接 URL（含端口号）
    private func buildURL() -> String? {
        var urlStr = urlTextField.text?.trimmingCharacters(in: .whitespaces) ?? ""
        guard !urlStr.isEmpty else {
            appendLog("⚠️ 请输入 socket 地址")
            return nil
        }
        if let port = portTextField.text, !port.isEmpty, !urlStr.contains(":\(port)") {
            urlStr = urlStr.hasSuffix("/") ? String(urlStr.dropLast()) : urlStr
            urlStr += ":\(port)"
        }
        return urlStr
    }

    /// 追加日志到日志框
    private func appendLog(_ text: String) {
        let clean = text.hasPrefix("LOG:") ? text.replacingOccurrences(of: "LOG: ", with: "") : text
        logTextView.text += clean + "\n"
        scrollLogToBottom()
    }

    /// 滚动日志到底部
    private func scrollLogToBottom() {
        guard logTextView.text.count > 0 else { return }
        let range = NSRange(location: logTextView.text.count - 1, length: 1)
        logTextView.scrollRangeToVisible(range)
    }

    /// 更新状态标签样式
    private func updateStatusLabel(_ state: ZWBSocketState) {
        switch state {
        case .connected:
            statusLabel.text = "● 已连接"
            statusLabel.textColor = .systemGreen
        case .connecting:
            statusLabel.text = "● 连接中..."
            statusLabel.textColor = .systemOrange
        case .disconnected:
            statusLabel.text = "● 未连接"
            statusLabel.textColor = .systemGray
        }
    }

    /// 同步连接按钮与终止按钮状态
    private func updateConnectButton(_ state: ZWBSocketState) {
        switch state {
        case .connected:
            connectButton.setTitle("断开连接", for: .normal)
            connectButton.backgroundColor = .systemOrange
            stopButton.isEnabled = true
            stopButton.backgroundColor = .systemRed
        case .connecting:
            connectButton.setTitle("连接中...", for: .normal)
            connectButton.backgroundColor = .systemGray
            stopButton.isEnabled = false
            stopButton.backgroundColor = .systemGray
        case .disconnected:
            connectButton.setTitle("socket登录", for: .normal)
            connectButton.backgroundColor = .systemBlue
            stopButton.isEnabled = false
            stopButton.backgroundColor = .systemGray
        }
    }
}

// MARK: - UITextFieldDelegate

extension ViewController: UITextFieldDelegate {

    /// 键盘 return 键发送消息
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField == sendInputField { sendTapped() }
        textField.resignFirstResponder()
        return true
    }
}
