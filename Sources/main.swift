import AppKit

class IconView: NSView {
  override var isFlipped: Bool { true }
  override func draw(_ dirtyRect: NSRect) {
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.scaleBy(x: 8, y: 8)
    let shape = NSBezierPath(
      roundedRect: NSRect(x: 5, y: 5, width: 54, height: 54), xRadius: 12, yRadius: 12)
    shape.addClip()
    pixel(0, 0, 64, 64, 0x292745)
    pixel(0, 41, 64, 23, 0x4f436d)
    for i in 0..<6 {
      pixel(0, 48 + i * 2, 64, 2, [0x8df4e0, 0x46cdda, 0x2abacf, 0x218abb, 0x306498, 0x334783][i])
    }
    otter(31, 56, 0, happy: true, scale: 2)
    pixel(15, 49, 14, 2, 0xd8fff4)
    pixel(33, 53, 13, 2, 0x8df4e0)
    glint(13, 17, gold)
  }
}
class ShelfWindow: NSWindow {
  override var canBecomeKey: Bool { true }
}
class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
  let defaults = UserDefaults.standard
  let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
  let menu = NSMenu()
  let buddy = Companion(frame: NSRect(x: 0, y: 0, width: 164, height: 132))
  let shelf = Shelf(frame: NSRect(x: 0, y: 0, width: 792, height: 618))
  let panel = NSPanel(
    contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
    defer: false)
  let readout = Readout(frame: NSRect(origin: .zero, size: Readout.size))
  let infoPanel = NSPanel(
    contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
    defer: false)
  let library = ShelfWindow(
    contentRect: .zero, styleMask: [.borderless, .closable], backing: .buffered, defer: false)
  let history = History(), queue = DispatchQueue(label: "WaterShelf.history", qos: .utility)
  var usageReader = UsageReader()
  var tokenMode: Bool { defaults.bool(forKey: "tokenMode") }
  var data = Snapshot(), todayCount = 0
  var target = NSRect.zero
  var pours = PourState()
  func displayVolume(_ n: Int, day: Date, rolling: Bool = false, now: Date) -> Double {
    return pours.estimate(
      count: n, water: water, day: day, rolling: rolling, now: now, reduced: reduced)
  }
  var liveToday: Double {
    let now = Date()
    return displayVolume(todayCount, day: now, now: now)
  }
  var water = Water(rawValue: UserDefaults.standard.object(forKey: "mode") as? Int ?? 1) ?? .grid
  var previewUntil = Date.distantPast
  var demoing: Bool { previewUntil.timeIntervalSinceNow > -3.0 }
  var working: Bool { demoing ? previewUntil.timeIntervalSinceNow > 0 : !data.running.isEmpty }
  var celebrating: Bool {
    let age = Date().timeIntervalSince(buddy.finish)
    return !working && age >= PourState.settling && age < PourState.settling + 1.6
  }
  var hidden: Bool { defaults.bool(forKey: "hidden") }

  var timer: Timer?
  var returnTo: NSRunningApplication?
  var step = 0, reading = false, dataVersion = 0
  var waveUntil = Date.distantPast
  var waving: Bool { waveUntil.timeIntervalSinceNow > 0 }
  func wave() { waveUntil = Date().addingTimeInterval(1) }
  var reduced: Bool {
    NSWorkspace.shared.accessibilityDisplayShouldReduceMotion || defaults.bool(forKey: "reduce")
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    shelf.app = self
    buddy.app = self
    status.button?.image = NSImage(
      systemSymbolName: "drop.fill", accessibilityDescription: "Water Shelf")
    status.menu = menu
    menu.delegate = self
    panel.setContentSize(buddy.frame.size)
    panel.contentView = buddy
    panel.level = .floating
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = false
    panel.hidesOnDeactivate = false
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    panel.acceptsMouseMovedEvents = true
    infoPanel.setContentSize(Readout.size)
    infoPanel.contentView = readout
    infoPanel.level = .floating
    infoPanel.isOpaque = false
    infoPanel.backgroundColor = .clear
    infoPanel.hasShadow = false
    infoPanel.hidesOnDeactivate = false
    infoPanel.ignoresMouseEvents = true
    infoPanel.collectionBehavior = panel.collectionBehavior
    library.setContentSize(shelf.frame.size)
    library.contentView = shelf
    library.isOpaque = false
    library.backgroundColor = .clear
    library.title = "Water Shelf"
    library.acceptsMouseMovedEvents = true
    library.isReleasedWhenClosed = false
    shelf.wantsLayer = true
    shelf.layer?.cornerRadius = 18
    shelf.layer?.masksToBounds = true
    library.center()
    NotificationCenter.default.addObserver(
      self, selector: #selector(closing), name: NSWindow.willCloseNotification, object: library)
    if CommandLine.arguments.contains("--icon") {
      let icon = IconView(frame: NSRect(x: 0, y: 0, width: 512, height: 512))
      export(icon, "icon")
      exit(0)
    }
    if CommandLine.arguments.contains("--preview") {
      water = .grid
      let stack = PreviewStack(frame: NSRect(x: 0, y: 0, width: 164, height: 228))
      stack.app = self
      for i in 0..<56 {
        buddy.tick = i
        let sample = Reading(self, at: Date(), sampleAge: Double(i) / 8)
        buddy.reading = sample
        if i.isMultiple(of: 2) { readout.reading = sample }
        export(stack, "frame-\(i)")
      }
      exit(0)
    }
    if CommandLine.arguments.contains("--demo") {
      // Public artwork must always use synthetic activity.
      let calendar = Calendar.current
      let today = calendar.startOfDay(for: Date())
      let prompts = [8, 21, 34, 4, 60, 15, 93, 10, 25, 53, 7, 17]
      water = .grid
      for (i, count) in prompts.enumerated() {
        let day = calendar.date(byAdding: .day, value: i - 11, to: today)!
        data.dates.append(contentsOf: Array(repeating: day, count: count))
      }
      todayCount = prompts.last!
      export(shelf, "library")
      exit(0)
    }
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(focusChanged), name: NSWorkspace.didActivateApplicationNotification,
      object: nil)
    if CommandLine.arguments.contains("--library") { showShelf() }
    poll()
    follow()
    timer = Timer.scheduledTimer(withTimeInterval: 0.125, repeats: true) { [weak self] _ in
      self?.frame()
    }
    timer?.tolerance = 0.01
  }
  func export(_ view: NSView, _ name: String) {
    let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
    view.cacheDisplay(in: view.bounds, to: rep)
    try! rep.representation(using: .png, properties: [:])!.write(
      to: URL(fileURLWithPath: "\(name).png"))
  }
  @objc func focusChanged() {
    follow()
    if panel.isVisible { poll() }
  }
  func updateReadout() {
    guard panel.isVisible, !buddy.dragging, let reading = buddy.reading,
      buddy.hover.x >= 0 || reading.working || reading.flowing || reading.happy || reading.preview
        || reading.offline
    else {
      if infoPanel.isVisible { infoPanel.orderOut(nil) }
      return
    }
    let origin = Readout.position(around: panel.frame, inside: target)
    if infoPanel.frame.origin != origin { infoPanel.setFrameOrigin(origin) }
    // Sample digits at 4 Hz while the art continues at 8 fps. Mouse movement never resets the clock.
    if !infoPanel.isVisible || step.isMultiple(of: 2) || reading.offline != readout.reading?.offline
    {
      if readout.reading != reading {
        readout.reading = reading
        readout.needsDisplay = true
      }
    }
    if !infoPanel.isVisible { infoPanel.orderFrontRegardless() }
  }
  func frame() {
    step += 1
    if step % 4 == 0 && !buddy.dragging { follow() }
    let visible = panel.isVisible || library.isVisible
    if step % (visible ? 8 : 80) == 0 { poll() }
    if !visible { return }
    let fast =
      working || waving || celebrating
      || Date().timeIntervalSince(buddy.finish) < PourState.settling
      || Date().timeIntervalSince(buddy.start) < 2
    if reduced && step % 8 != 0 { return }
    if !fast && step % 4 != 0 { return }
    let tick = reduced ? 0 : step
    if panel.isVisible {
      buddy.reading = Reading(self, at: Date())
      updateReadout()
      buddy.tick = tick
      buddy.needsDisplay = true
    }
    if library.isVisible && library.occlusionState.contains(.visible) {
      shelf.tick = tick
      shelf.needsDisplay = true
    }
  }
  func poll() {
    if reading { return }
    reading = true
    let enabled = tokenMode
    queue.async { [self] in
      let next = history.read()
      let workload = enabled && next.error == nil ? usageReader.read(next) : Workload()
      DispatchQueue.main.async { [self] in
        reading = false
        guard enabled == tokenMode else {
          poll()
          return
        }
        if next.error == nil {
          pours.update(workload, now: Date())
          pours.observe(next, now: Date())
        }
        if next.error == nil && data.error == nil
          && (data.latest != nil || !data.runningDates.isEmpty)
        {
          let newPrompt = next.latest != data.latest
          if newPrompt { buddy.start = Date() }
          if !data.running.subtracting(next.running).isEmpty || (newPrompt && next.running.isEmpty)
          {
            buddy.finish = Date()
          }
        }
        if next.error == nil {
          if next.dates != data.dates { dataVersion += 1 }
          data = next
        } else {
          data.error = next.error
        }
        todayCount = data.count(on: Date())
        status.button?.toolTip =
          data.error ?? "Water Shelf · Today ≈ \(ml(liveToday)) · \(water.label)"
        if panel.isVisible {
          buddy.reading = Reading(self, at: Date())
          updateReadout()
          buddy.needsDisplay = true
        }
        if library.isVisible { shelf.needsDisplay = true }
      }
    }
  }
  func follow() {
    guard !hidden, !library.isVisible, let front = NSWorkspace.shared.frontmostApplication,
      front.bundleIdentifier == "com.openai.codex",
      let frame = codexFrame(pid: front.processIdentifier)
    else {
      if panel.isVisible {
        infoPanel.orderOut(nil)
        panel.orderOut(nil)
        buddy.hover = NSPoint(x: -1, y: -1)
      }
      return
    }
    if frame != target || !panel.isVisible {
      target = frame
      place(nil)
      buddy.reading = Reading(self, at: Date())
      panel.orderFrontRegardless()
      updateReadout()
    }
  }
  func codexFrame(pid: pid_t) -> NSRect? {
    guard
      let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], 0)
        as? [[String: Any]],
      let screen = NSScreen.screens.first
    else { return nil }
    for w in windows
    where w[kCGWindowOwnerPID as String] as? Int32 == pid
      && w[kCGWindowLayer as String] as? Int == 0
    {
      guard let b = w[kCGWindowBounds as String] as? [String: Double], let x = b["X"],
        let y = b["Y"],
        let width = b["Width"], let height = b["Height"], width > 320, height > 240
      else { continue }
      let frame = NSRect(x: x, y: screen.frame.height - y - height, width: width, height: height)
      if let visible = NSScreen.screens.map({ frame.intersection($0.visibleFrame) }).max(by: {
        $0.width * $0.height < $1.width * $1.height
      }),
        visible.width > 170, visible.height > 145
      {
        return visible
      }
    }
    return nil
  }
  func place(_ pos: NSPoint?) {
    let w = max(1, target.width - panel.frame.width - 12)
    let h = max(1, target.height - panel.frame.height - 12)
    let x0 = target.minX + 6
    let y0 = target.minY + 6
    if let pos {
      defaults.set(min(1, max(0, (pos.x - x0) / w)), forKey: "x")
      defaults.set(min(1, max(0, (pos.y - y0) / h)), forKey: "y")
    }
    let x = defaults.object(forKey: "x") as? Double ?? 0.99
    let y = defaults.object(forKey: "y") as? Double ?? 0.21
    panel.setFrameOrigin(NSPoint(x: round(x0 + w * x), y: round(y0 + h * y)))
    updateReadout()
  }
  @objc func closing() {
    shelf.inspector = nil
    if NSApp.isActive && returnTo?.bundleIdentifier == "com.openai.codex" { returnTo?.activate() }
    returnTo = nil
  }
  @objc func showShelf() {
    if !library.isVisible { returnTo = NSWorkspace.shared.frontmostApplication }
    infoPanel.orderOut(nil)
    panel.orderOut(nil)
    poll()
    if !library.isVisible {
      shelf.today()
      library.center()
    }
    NSApp.activate(ignoringOtherApps: true)
    library.makeKeyAndOrderFront(nil)
    library.makeFirstResponder(shelf)
  }
  @objc func toggleUsage() {
    defaults.set(!tokenMode, forKey: "tokenMode")
    if !tokenMode {
      shelf.inspector = nil
      pours.update(Workload(), now: Date())
      queue.async { [self] in usageReader = UsageReader() }
    }
    poll()
  }
  @objc func detailsToday() {
    showUsage(day: Calendar.current.startOfDay(for: Date()), rolling: false)
  }
  @objc func toggle() {
    defaults.set(!hidden, forKey: "hidden")
    follow()
  }
  @objc func reset() {
    for key in ["hidden", "x", "y"] { defaults.removeObject(forKey: key) }
    target = .zero
    follow()
  }
  @objc func reduce() { defaults.set(!defaults.bool(forKey: "reduce"), forKey: "reduce") }
  @objc func preview() {
    buddy.start = Date()
    previewUntil = buddy.start.addingTimeInterval(4)
    buddy.finish = previewUntil
  }
  @objc func mode(_ sender: NSMenuItem) {
    water = Water(rawValue: sender.tag) ?? .grid
    defaults.set(water.rawValue, forKey: "mode")
    shelf.needsDisplay = true
    buddy.needsDisplay = true
    poll()
  }
  func modes() -> NSMenu {
    let list = NSMenu()
    for w in Water.allCases {
      let i = list.addItem(
        withTitle: "\(w.name) · \(ml(w.rate))", action: #selector(mode(_:)), keyEquivalent: "")
      i.target = self
      i.tag = w.rawValue
      i.state = w == water ? .on : .off
    }
    return list
  }
  func chooseWater(_ view: NSView, _ whereAt: NSPoint) {
    modes().popUp(positioning: nil, at: whereAt, in: view)
  }
  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.removeAllItems()
    func item(_ title: String, _ action: Selector?) -> NSMenuItem {
      let i = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
      i.target = self
      return i
    }
    _ = item(data.error ?? "Today ≈ \(ml(liveToday)) · \(todayCount) prompts", nil)
    _ = item("Open Water Shelf", #selector(showShelf))
    item(water.label, nil).submenu = modes()
    item("Weight estimates by tokens", #selector(toggleUsage)).state = tokenMode ? .on : .off
    if tokenMode { _ = item("Today’s token details", #selector(detailsToday)) }
    menu.addItem(.separator())
    _ = item(hidden ? "Show Pip in Codex" : "Hide Pip", #selector(toggle))
    _ = item("Recenter Pip in Codex", #selector(reset))
    _ = item("Preview animation", #selector(preview))
    item("Reduce motion", #selector(reduce)).state = reduced ? .on : .off
    menu.addItem(.separator())
    _ = item("How estimates work", #selector(explain))
    _ = item("Quit Water Shelf", #selector(quit))
  }
  @objc func quit() { NSApp.terminate(nil) }
  @objc func explain() {
    let alert = NSAlert()
    let mode = tokenMode ? "Token weighting" : "Fixed amount per prompt"
    let example =
      tokenMode
      ? "We subtract cached input and add output once. Reasoning is already in output. We divide these active tokens by your average over the previous 30 days, then multiply by the selected rate.\n\nFor example, 2,000 active tokens ÷ 4,000 average × \(ml(water.rate)) ≈ \(ml(water.rate / 2)).\n\nWith fewer than 20 tracked prior prompts or no usable usage at completion, we use the full rate. Open Token details to check coverage."
      : "Multiply the number of prompts by the selected rate. For example, 25 prompts × \(ml(water.rate)) gives \(ml(water.volume(25))).\n\nFor an experimental comparison based on your recent workload, choose “Weight estimates by tokens” in the droplet menu."
    alert.messageText = "How Water Shelf estimates water use"
    alert.informativeText = """
      \(mode) · \(water.label) · \(ml(water.rate)) reference rate

      \(example)

      The rates are averages from OpenAI’s study. Actual water use depends on the model, hardware, cooling and electricity supply. Water Shelf cannot measure it directly.
      """
    alert.addButton(withTitle: "Done")
    alert.addButton(withTitle: "Calculation guide")
    alert.addButton(withTitle: "OpenAI report")
    switch alert.runModal() {
    case .alertSecondButtonReturn:
      NSWorkspace.shared.open(
        URL(string: "https://github.com/Aniket-pd/water-shelf/blob/main/docs/calculation.md")!)
    case .alertThirdButtonReturn:
      NSWorkspace.shared.open(
        URL(string: "https://cdn.openai.com/pdf/inference-energy-and-water-use.pdf#page=11")!)
    default: break
    }
  }
}
let application = NSApplication.shared
let app = App()
application.setActivationPolicy(.accessory)
application.delegate = app
application.run()
