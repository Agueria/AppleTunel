import Foundation

public final class TunnelSession: @unchecked Sendable {
    public enum SessionError: Error {
        case proxyFailed
        case pacWriteFailed
    }

    public private(set) var settings: AppSettings
    public private(set) var proxy: ProxyServer?
    public private(set) var pacEnabled = false
    public private(set) var lastBundle: NetworkSnapshotBundle?
    public private(set) var lastLaunchEnvironment: LaunchEnvironmentSnapshot?
    public private(set) var currentFingerprint = NetworkFingerprint.current()

    private let configurator: NetworkConfigurator
    private let launchEnvironment: LaunchEnvironment
    private var watchdog: DispatchSourceTimer?
    private var memory = MethodMemory.load()
    private var isRestarting = false

    public init(
        settings: AppSettings = SettingsStore.load(),
        configurator: NetworkConfigurator = NetworkConfigurator(runner: PrivilegedNetwork.run),
        launchEnvironment: LaunchEnvironment = LaunchEnvironment()
    ) {
        self.settings = settings
        self.configurator = configurator
        self.launchEnvironment = launchEnvironment
        if let data = try? Data(contentsOf: AppPaths.snapshotFile) {
            lastBundle = try? NetworkSnapshotBundle.decode(data)
        }
        if let data = try? Data(contentsOf: AppPaths.launchEnvironmentFile) {
            lastLaunchEnvironment = try? JSONDecoder().decode(LaunchEnvironmentSnapshot.self, from: data)
        }
    }

    public var isRunning: Bool { proxy?.isRunning == true }

    public var boundPort: UInt16 { proxy?.boundPort ?? settings.proxyPort }

    public var helperReachable: Bool { HelperClient.isReachable() }

    public func updateSettings(_ settings: AppSettings) throws {
        self.settings = settings
        try SettingsStore.save(settings)
        if isRunning {
            try writePAC()
        }
    }

    public func startProxy() throws {
        stopProxyOnly()
        let fingerprint = NetworkFingerprint.current()
        currentFingerprint = fingerprint
        let method: DesyncMethod
        if settings.automaticMethod {
            method = memory.method(for: fingerprint) ?? .split2
        } else {
            method = settings.method
        }
        let server = ProxyServer(
            configuration: .init(
                host: "127.0.0.1",
                port: settings.proxyPort,
                method: method,
                exclusions: DomainList(settings.exclusions),
                automaticMethod: settings.automaticMethod,
                hostMethods: memory.hosts,
                onHostMethod: { [weak self] host, chosen in
                    self?.rememberHostMethod(host, chosen)
                }
            )
        )
        try server.start()
        proxy = server
        try writePAC()
        startWatchdog()
    }

    public func enableSystemPAC() throws {
        guard let proxy, PACSafety.canEnable(proxyListening: ProxyServer.isListening(port: proxy.boundPort)) else {
            throw NetworkConfigurator.ConfigError.proxyNotListening
        }
        if !pacEnabled {
            let bundle = try configurator.snapshotAll()
            lastBundle = bundle
            let environment = launchEnvironment.snapshot()
            lastLaunchEnvironment = environment
            try AppPaths.ensureSupportDirectory()
            try bundle.encode().write(to: AppPaths.snapshotFile, options: .atomic)
            try JSONEncoder.pretty.encode(environment).write(to: AppPaths.launchEnvironmentFile, options: .atomic)
        }
        let pacURL = AppPaths.pacFile.absoluteString
        let host = "127.0.0.1"
        let port = proxy.boundPort
        if helperReachable {
            for service in try configurator.activeServices() {
                let response = try HelperClient.send(.applyProxies(service: service, url: pacURL, host: host, port: port))
                guard response.ok else {
                    throw NetworkConfigurator.ConfigError.commandFailed(response.message)
                }
            }
        } else {
            try configurator.enableAppProxiesOnAllServices(
                pacURL: pacURL,
                host: host,
                port: port,
                proxyListening: true
            )
        }
        launchEnvironment.apply(host: host, port: port)
        pacEnabled = true
    }

    public func restoreNetwork() throws {
        stopWatchdog()
        if let bundle = lastBundle {
            if helperReachable {
                for snapshot in bundle.snapshots {
                    let response = try HelperClient.send(.restore(snapshot))
                    guard response.ok else {
                        throw NetworkConfigurator.ConfigError.commandFailed(response.message)
                    }
                }
            } else {
                try configurator.restore(bundle)
            }
        } else if pacEnabled {
            throw NetworkConfigurator.ConfigError.missingSnapshot
        }
        if let environment = lastLaunchEnvironment {
            launchEnvironment.restore(environment)
        }
        pacEnabled = false
    }

    public func stop() {
        try? restoreNetwork()
        stopProxyOnly()
    }

    public func restartProxyKeepingPAC() throws {
        isRestarting = true
        defer { isRestarting = false }
        try startProxy()
    }

    public func recoverIfNeeded() {
        let listening = proxy.map { ProxyServer.isListening(port: $0.boundPort) } ?? false
        if PACSafety.shouldDisable(pacEnabled: pacEnabled, proxyListening: listening, restarting: isRestarting) {
            try? restoreNetwork()
        }
        let currentPAC = currentAutoProxyURL()
        if RecoverPolicy.shouldRestoreLeftover(
            snapshotExists: lastBundle != nil,
            proxyRunning: isRunning,
            currentPACURL: currentPAC,
            ourPACURL: AppPaths.pacFile.absoluteString
        ) {
            try? restoreNetwork()
        }
    }

    @discardableResult
    public func handleNetworkChange() -> NetworkChangePlan {
        let fingerprint = NetworkFingerprint.current()
        let changed = fingerprint != currentFingerprint
        currentFingerprint = fingerprint
        recoverIfNeeded()
        let plan = NetworkChangePlan.decide(
            pacEnabled: pacEnabled,
            proxyRunning: isRunning,
            fingerprintChanged: changed,
            automatic: settings.automaticMethod,
            rememberedMethod: memory.method(for: fingerprint) != nil
        )
        guard plan.restartProxy || plan.reapplyPAC else { return plan }
        isRestarting = true
        defer { isRestarting = false }
        if plan.useRememberedMethod, let saved = memory.method(for: fingerprint) {
            settings.method = saved
        }
        if plan.restartProxy {
            try? startProxy()
        }
        if plan.reapplyPAC {
            try? enableSystemPAC()
        }
        return plan
    }

    private func currentAutoProxyURL() -> String? {
        guard let service = try? configurator.primaryService(),
              let snapshot = try? configurator.snapshot(service: service)
        else {
            return nil
        }
        return snapshot.autoProxyEnabled ? snapshot.autoProxyURL : nil
    }

    public func saveSelectedMethod(_ method: DesyncMethod) throws {
        try AppPaths.ensureSupportDirectory()
        let data = try JSONEncoder.pretty.encode(["method": method.rawValue])
        try data.write(to: AppPaths.methodFile, options: .atomic)
        settings.method = method
        memory.save(method, for: currentFingerprint)
        try memory.persist()
    }

    private func rememberHostMethod(_ host: String, _ method: DesyncMethod) {
        memory.save(method, forHost: host)
        try? memory.persist()
    }

    public func uninstall(removeSupportFiles: Bool) throws {
        let steps = UninstallPlan.steps(hasSnapshot: lastBundle != nil)
        for step in steps {
            switch step {
            case .restoreNetwork:
                try restoreNetwork()
            case .disableAutoProxy:
                for service in (try? configurator.activeServices()) ?? [] {
                    _ = try? PrivilegedNetwork.run(["-setautoproxystate", service, "off"])
                    _ = try? PrivilegedNetwork.run(["-setwebproxystate", service, "off"])
                    _ = try? PrivilegedNetwork.run(["-setsecurewebproxystate", service, "off"])
                    _ = try? PrivilegedNetwork.run(["-setsocksfirewallproxystate", service, "off"])
                }
                if let environment = lastLaunchEnvironment {
                    launchEnvironment.restore(environment)
                } else {
                    launchEnvironment.restore(LaunchEnvironmentSnapshot(values: [:]))
                }
            case .removeSupportDirectory:
                stopProxyOnly()
                if removeSupportFiles {
                    try? FileManager.default.removeItem(at: AppPaths.supportDirectory)
                }
            }
        }
    }

    private func writePAC() throws {
        try AppPaths.ensureSupportDirectory()
        let pac = PACGenerator.make(
            proxyHost: "127.0.0.1",
            proxyPort: boundPort,
            exclusions: settings.exclusions
        )
        try pac.write(to: AppPaths.pacFile, atomically: true, encoding: .utf8)
    }

    private func startWatchdog() {
        stopWatchdog()
        let timer = DispatchSource.makeTimerSource(queue: DispatchQueue.global(qos: .utility))
        timer.schedule(deadline: .now() + 2, repeating: 2)
        timer.setEventHandler { [weak self] in
            self?.recoverIfNeeded()
        }
        timer.resume()
        watchdog = timer
    }

    private func stopWatchdog() {
        watchdog?.cancel()
        watchdog = nil
    }

    private func stopProxyOnly() {
        proxy?.stop()
        proxy = nil
    }
}
