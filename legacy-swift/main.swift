import AppKit

final class PetView: NSView {
    override var isFlipped: Bool { true }
    var useCat = UserDefaults.standard.bool(forKey: "useCat") {
        didSet {
            UserDefaults.standard.set(useCat, forKey: "useCat")
            needsDisplay = true
        }
    }
    private let portrait: CGImage = {
        guard let url = Bundle.main.url(forResource: "Portrait", withExtension: "png"),
              let image = NSImage(contentsOf: url)?.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            fatalError("无法加载 Portrait.png")
        }
        return image
    }()
    var overheated = false
    var activity = Activity.idle
    var onGrab: (() -> Void)?
    var sleeping = false
    var happyUntil: TimeInterval = 0
    private var start = NSPoint.zero
    private var origin = NSPoint.zero
    private var dragged = false

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        context.clear(bounds)
        let now = ProcessInfo.processInfo.systemUptime
        drawPet(in: context, portrait: useCat ? nil : portrait, time: now, sleeping: sleeping, affection: max(0, happyUntil - now), activity: activity, overheated: overheated && !sleeping)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {
        onGrab?()
        start = NSEvent.mouseLocation
        origin = window?.frame.origin ?? .zero
        dragged = false
    }

    override func mouseDragged(with event: NSEvent) {
        let pointer = NSEvent.mouseLocation
        let dx = pointer.x - start.x
        let dy = pointer.y - start.y
        guard dragged || hypot(dx, dy) > 3 else { return }
        dragged = true
        window?.setFrameOrigin(NSPoint(x: origin.x + dx, y: origin.y + dy))
    }

    override func mouseUp(with event: NSEvent) {
        if dragged {
            if let window, let screen = window.screen {
                window.setFrame(window.frame.intersectionClamped(to: screen.visibleFrame), display: true)
            }
        } else {
            sleeping = false
            happyUntil = ProcessInfo.processInfo.systemUptime + 1
        }
    }
}

extension NSRect {
    func intersectionClamped(to area: NSRect) -> NSRect {
        var result = self
        result.origin.x = min(max(minX, area.minX), area.maxX - width)
        result.origin.y = min(max(minY, area.minY), area.maxY - height)
        return result
    }
}

final class PetApp: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let monitor = ActivityMonitor()
    let bubble = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    let label = NSTextField(labelWithString: "")
    private var home: NSPoint?
    private var runStart = 0.0
    private var distance = 0.0
    let pet = PetView(frame: NSRect(x: 0, y: 0, width: 180, height: 180))
    let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    let catItem = NSMenuItem(title: "原版小橘", action: #selector(selectTemplate(_:)), keyEquivalent: "")
    let photoItem = NSMenuItem(title: "自定义照片", action: #selector(selectTemplate(_:)), keyEquivalent: "")
    let sleepItem = NSMenuItem(title: "睡觉", action: #selector(toggleSleep), keyEquivalent: "")
    let passItem = NSMenuItem(title: "鼠标穿透", action: #selector(togglePass), keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        panel.setContentSize(pet.frame.size)
        panel.contentView = pet
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        bubble.backgroundColor = .clear
        bubble.isOpaque = false
        bubble.hasShadow = false
        bubble.ignoresMouseEvents = true
        bubble.hidesOnDeactivate = false
        bubble.level = panel.level
        bubble.collectionBehavior = panel.collectionBehavior
        label.font = .systemFont(ofSize: 14, weight: .semibold)
        label.textColor = .white
        label.alignment = .center
        label.backgroundColor = NSColor(calibratedWhite: 0.13, alpha: 0.92)
        label.drawsBackground = true
        label.wantsLayer = true
        label.layer?.cornerRadius = 12
        label.layer?.masksToBounds = true
        bubble.contentView = label
        pet.onGrab = { [weak self] in self?.home = nil }
        resetPosition()
        panel.orderFrontRegardless()
        status.button?.image = NSImage(systemSymbolName: "pawprint.fill", accessibilityDescription: "小橘")
        let menu = NSMenu()
        menu.delegate = self
        menu.addItem(sleepItem)
        menu.addItem(passItem)
        let templates = NSMenu()
        for item in [catItem, photoItem] {
            item.target = self
            templates.addItem(item)
        }
        menu.addItem(withTitle: "桌宠模板", action: nil, keyEquivalent: "").submenu = templates
        let preview = NSMenu()
        for event in Activity.allCases.dropFirst() {
            let item = preview.addItem(withTitle: event.title, action: #selector(showPreview(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = event.rawValue
        }
        menu.addItem(withTitle: "动作预览", action: nil, keyEquivalent: "").submenu = preview
        menu.addItem(withTitle: "回到右下角", action: #selector(resetPosition), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "退出小橘", action: #selector(quit), keyEquivalent: "q")
        for item in menu.items { item.target = self }
        status.menu = menu
        pet.menu = menu
        let timer = Timer(timeInterval: 1.0 / 20, target: self, selector: #selector(refresh), userInfo: nil, repeats: true)
        RunLoop.main.add(timer, forMode: .common)
    }

    @objc func selectTemplate(_ sender: NSMenuItem) {
        pet.useCat = sender === catItem
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        catItem.state = pet.useCat ? .on : .off
        photoItem.state = pet.useCat ? .off : .on
        sleepItem.title = pet.sleeping ? "叫醒" : "睡觉"
        passItem.state = panel.ignoresMouseEvents ? .on : .off
    }

    @objc func showPreview(_ sender: NSMenuItem) {
        guard let name = sender.representedObject as? String, let event = Activity(rawValue: name) else { return }
        pet.sleeping = false
        monitor.preview(event)
    }

    @objc func refresh() {
        let now = ProcessInfo.processInfo.systemUptime
        let event = monitor.update(now: now)
        pet.overheated = monitor.overheated
        let visible: Activity = pet.sleeping || pet.happyUntil > now ? .idle : event
        if pet.activity != visible {
            if let home { panel.setFrameOrigin(home) }
            home = nil
            pet.activity = visible
            if visible == .codex, let area = panel.screen?.visibleFrame {
                home = panel.frame.origin
                runStart = now
                distance = min(280, max(-280, NSEvent.mouseLocation.x - panel.frame.midX))
                if abs(distance) < 80 { distance = panel.frame.midX > area.midX ? -150 : 150 }
                distance = max(area.minX - panel.frame.minX, min(area.maxX - panel.frame.maxX, distance))
            }
            if visible == .idle || visible == .typing { bubble.orderOut(nil) }
            else {
                label.stringValue = visible.title
                bubble.setContentSize(NSSize(width: label.intrinsicContentSize.width + 26, height: 25))
                bubble.orderFrontRegardless()
            }
        }
        if let home {
            let elapsed = now - runStart
            let progress = max(0, min(1, elapsed, 5 - elapsed))
            panel.setFrameOrigin(NSPoint(x: home.x + distance * progress, y: home.y))
        }
        if bubble.isVisible, let area = panel.screen?.visibleFrame {
            var rect = bubble.frame
            rect.origin.x = panel.frame.midX - rect.width / 2
            rect.origin.y = panel.frame.maxY - 4
            if rect.maxY > area.maxY { rect.origin.y = panel.frame.minY - rect.height }
            bubble.setFrame(rect.intersectionClamped(to: area), display: true)
        }
        pet.needsDisplay = true
    }
    @objc func resetPosition() {
        home = nil
        guard let area = NSScreen.main?.visibleFrame else { return }
        panel.setFrameOrigin(NSPoint(x: area.maxX - panel.frame.width - 12, y: area.minY))
    }
    @objc func toggleSleep() {
        pet.happyUntil = 0
        pet.sleeping.toggle()
    }
    @objc func togglePass() { panel.ignoresMouseEvents.toggle() }
    @objc func quit() { NSApp.terminate(nil) }
}

let application = NSApplication.shared
let delegate = PetApp()
application.delegate = delegate
application.run()
