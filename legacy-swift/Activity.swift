import AppKit

// Only event names cross process boundaries. No command, keystroke or chat text.
enum Activity: String, CaseIterable {
    case idle, typing, building, success, failure, commit, rest, codex, hot

    var title: String {
        switch self {
        case .idle: return ""
        case .typing: return "跟着敲键盘"
        case .building: return "正在构建…"
        case .success: return "构建成功！"
        case .failure: return "构建失败了…"
        case .commit: return "提交成功！"
        case .rest: return "喝口水，休息一下吧"
        case .codex: return "Codex 已完成本轮"
        case .hot: return "CPU 好烫！"
        }
    }
}

struct WorkClock {
    private var start: Double?
    mutating func due(now: Double, idle: Double) -> Bool {
        if idle >= 300 {
            start = nil
            return false
        }
        if start == nil && idle < 2 { start = now }
        guard let start, now - start >= 3600, idle < 10 else { return false }
        self.start = now
        return true
    }
}

struct CPUCounter {
    private var previous: [UInt32] = []
    private var consecutive = 0
    private(set) var hot = false

    mutating func sample() {
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout.size(ofValue: info) / 4)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(host, HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return }
        let ticks = info.cpu_ticks
        let current = [ticks.0, ticks.1, ticks.2, ticks.3]
        defer { previous = current }
        guard !previous.isEmpty else { return }
        let delta = zip(current, previous).map { Double($0 &- $1) }
        let total = delta.reduce(0, +)
        guard total > 0 else { return }
        let usage = 1 - delta[Int(CPU_STATE_IDLE)] / total
        consecutive = usage >= 0.85 ? consecutive + 1 : 0
        if consecutive >= 5 { hot = true }
        if usage < 0.70 { hot = false }
    }
}

final class ActivityMonitor {
    private let editors = ["com.microsoft.VSCode", "com.microsoft.VSCodeInsiders", "com.todesktop.230313mzl4w4u92", "com.apple.dt.Xcode", "dev.zed.Zed", "com.apple.Terminal", "com.googlecode.iterm2", "com.mitchellh.ghostty", "com.exafunction.windsurf", "com.sublimetext.4"]
    private var clock = WorkClock()
    private var cpu = CPUCounter()
    var overheated: Bool { cpu.hot }
    private var nextSample = 0.0
    private var inEditor = false
    private var builds = [Double]()
    private var queue = [Activity]()
    private var current = Activity.idle
    private var until = 0.0
    private var tokens = [Int32]()

    init() {
        for event in [Activity.building, .success, .failure, .commit, .codex] {
            var token: Int32 = 0
            let result = notify_register_dispatch("local.desktop.MochiCat.\(event.rawValue)", &token, .main) { [weak self] _ in
                self?.receive(event, now: ProcessInfo.processInfo.systemUptime)
            }
            if result == 0 { tokens.append(token) }
            else { NSLog("小橘无法订阅 %@ (%d)", event.rawValue, result) }
        }
    }

    deinit { for token in tokens { notify_cancel(token) } }

    func receive(_ event: Activity, now: Double) {
        if event == .building {
            builds.append(now)
            return
        }
        if (event == .success || event == .failure), !builds.isEmpty { builds.removeFirst() }
        if queue.count < 12 { queue.append(event) }
    }

    func preview(_ event: Activity) {
        current = event
        until = ProcessInfo.processInfo.systemUptime + 5
    }

    func update(now: Double) -> Activity {
        if now >= nextSample {
            nextSample = now + 1
            cpu.sample()
            let bundle = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
            inEditor = editors.contains(bundle) || bundle.hasPrefix("com.jetbrains.")
            let idle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .init(rawValue: ~0)!)
            if clock.due(now: now, idle: idle) { receive(.rest, now: now) }
            builds.removeAll { now - $0 > 7200 }
        }
        if now < until { return current }
        if !queue.isEmpty {
            current = queue.removeFirst()
            until = now + (current == .rest ? 15 : 5)
            return current
        }
        if !builds.isEmpty { return .building }
        if cpu.hot { return .hot }
        if inEditor && CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown) < 0.45 { return .typing }
        return .idle
    }
}
