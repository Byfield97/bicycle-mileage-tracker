import Cocoa
import FlutterMacOS
import UserNotifications

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    // Transparent Flutter surface so the native sidebar vibrancy shows through
    // wherever Flutter paints nothing (the sidebar column).
    flutterViewController.backgroundColor = NSColor.clear

    // Native sidebar material (follows the window's active state like Finder).
    let vibrancyController = VibrancyContainerViewController()
    self.contentViewController = vibrancyController
    vibrancyController.addChild(flutterViewController)
    flutterViewController.view.frame = vibrancyController.view.bounds
    flutterViewController.view.autoresizingMask = [.width, .height]
    vibrancyController.view.addSubview(flutterViewController.view)

    // Unified, transparent title bar + toolbar (Big Sur+ style) so Flutter
    // draws the sidebar and toolbar directly under the traffic lights.
    self.title = "VeloTracker"
    self.titleVisibility = .hidden
    self.titlebarAppearsTransparent = true
    self.styleMask.insert(.fullSizeContentView)
    let toolbar = NSToolbar(identifier: "BicycleMileageTrackerToolbar")
    toolbar.showsBaselineSeparator = false
    toolbar.displayMode = .iconOnly
    self.toolbar = toolbar
    if #available(macOS 11.0, *) {
      self.toolbarStyle = .unified
      self.titlebarSeparatorStyle = .none
    }

    self.minSize = NSSize(width: 960, height: 640)
    self.setContentSize(NSSize(width: 1240, height: 820))
    self.center()
    self.setFrameAutosaveName("BicycleMileageTrackerMainWindow")

    RegisterGeneratedPlugins(registry: flutterViewController)
    MacICloudSyncBridge.register(with: flutterViewController.engine.binaryMessenger)
    MacNotificationsBridge.register(with: flutterViewController.engine.binaryMessenger)
    MacWindowBridge.register(
      with: flutterViewController.engine.binaryMessenger,
      window: self
    )

    super.awakeFromNib()
  }
}

/// Root view controller whose view is an `NSVisualEffectView` using the
/// system sidebar material.
final class VibrancyContainerViewController: NSViewController {
  override func loadView() {
    let effectView = NSVisualEffectView()
    effectView.material = .sidebar
    effectView.blendingMode = .behindWindow
    effectView.state = .followsWindowActiveState
    effectView.autoresizingMask = [.width, .height]
    self.view = effectView
  }
}

/// Window chrome bridge: system accent color, window dragging from the
/// Flutter-drawn toolbar, and the user's title-bar double-click preference.
final class MacWindowBridge: NSObject {
  private static var shared: MacWindowBridge?

  private weak var window: NSWindow?
  private let channel: FlutterMethodChannel

  private init(channel: FlutterMethodChannel, window: NSWindow) {
    self.channel = channel
    self.window = window
    super.init()
  }

  static func register(with messenger: FlutterBinaryMessenger, window: NSWindow) {
    let channel = FlutterMethodChannel(
      name: "com.bicycletracker/window",
      binaryMessenger: messenger
    )
    let bridge = MacWindowBridge(channel: channel, window: window)
    shared = bridge
    channel.setMethodCallHandler { call, result in
      bridge.handle(call: call, result: result)
    }

    NotificationCenter.default.addObserver(
      bridge,
      selector: #selector(accentDidChange),
      name: NSColor.systemColorsDidChangeNotification,
      object: nil
    )
    DistributedNotificationCenter.default().addObserver(
      bridge,
      selector: #selector(accentDidChange),
      name: NSNotification.Name("AppleColorPreferencesChangedNotification"),
      object: nil
    )
  }

  private func handle(call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getAccentColor":
      result(Self.accentColorARGB())

    case "startDrag":
      if let window = window, let event = window.currentEvent ?? NSApp.currentEvent {
        window.performDrag(with: event)
      }
      result(nil)

    case "titlebarDoubleClick":
      guard let window = window else {
        result(nil)
        return
      }
      let action = UserDefaults.standard.string(forKey: "AppleActionOnDoubleClick") ?? "Maximize"
      switch action {
      case "Minimize":
        window.miniaturize(nil)
      case "None":
        break
      default:
        window.zoom(nil)
      }
      result(nil)

    case "setAppIcon":
      DispatchQueue.main.async {
        if let typedData = call.arguments as? FlutterStandardTypedData,
           let image = NSImage(data: typedData.data) {
          NSApplication.shared.applicationIconImage = image
        } else {
          NSApplication.shared.applicationIconImage = nil
        }
        result(nil)
      }

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  @objc private func accentDidChange() {
    DispatchQueue.main.async {
      self.channel.invokeMethod("accentColorChanged", arguments: Self.accentColorARGB())
    }
  }

  private static func accentColorARGB() -> Int {
    let color = NSColor.controlAccentColor.usingColorSpace(.sRGB)
      ?? NSColor.systemBlue.usingColorSpace(.sRGB)!
    let a = Int(round(color.alphaComponent * 255))
    let r = Int(round(color.redComponent * 255))
    let g = Int(round(color.greenComponent * 255))
    let b = Int(round(color.blueComponent * 255))
    return (a << 24) | (r << 16) | (g << 8) | b
  }
}

/// Native macOS bridge supporting both Apple's native iCloud Ubiquity Container
/// (when signed with an Apple Developer iCloud capability) and a persisted
/// security-scoped iCloud Drive folder bookmark (works immediately in unsigned
/// local builds as well).
final class MacICloudSyncBridge {
  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "com.bicycletracker/icloud",
      binaryMessenger: messenger
    )
    let bridge = MacICloudSyncBridge()
    channel.setMethodCallHandler { call, result in
      bridge.handle(call: call, result: result)
    }
  }

  private func handle(call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]

    switch call.method {
    case "checkNativeICloud":
      DispatchQueue.global(qos: .userInitiated).async {
        if let docsURL = self.nativeUbiquityDocumentsURL() {
          DispatchQueue.main.async {
            result(["available": true, "path": docsURL.path])
          }
        } else {
          DispatchQueue.main.async {
            result(["available": false])
          }
        }
      }

    case "pickICloudDriveFolder":
      DispatchQueue.main.async {
        let panel = NSOpenPanel()
        panel.title = "Choose iCloud Drive Sync Folder"
        panel.message = "Select or create a folder inside iCloud Drive to sync your bikes, rides, components, and photos."
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false

        let cloudDocs = FileManager.default.homeDirectoryForCurrentUser
          .appendingPathComponent("Library/Mobile Documents/com~apple~CloudDocs")
        if FileManager.default.fileExists(atPath: cloudDocs.path) {
          panel.directoryURL = cloudDocs
        }

        if panel.runModal() == .OK, let url = panel.url {
          do {
            let bookmark = try url.bookmarkData(
              options: [.withSecurityScope],
              includingResourceValuesForKeys: nil,
              relativeTo: nil
            )
            result([
              "bookmark": bookmark.base64EncodedString(),
              "path": url.path,
            ])
          } catch {
            result(
              FlutterError(
                code: "BOOKMARK_ERROR",
                message: "Could not save folder permission: \(error.localizedDescription)",
                details: nil
              )
            )
          }
        } else {
          result(nil)
        }
      }

    case "readSyncFile":
      guard let fileName = args["fileName"] as? String else {
        result(FlutterError(code: "BAD_ARGS", message: "Missing fileName", details: nil))
        return
      }
      let bookmarkBase64 = args["bookmark"] as? String
      withResolvedRoot(bookmarkBase64: bookmarkBase64, result: result) { rootURL in
        let fileURL = rootURL.appendingPathComponent(fileName)
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
          return nil
        }
        return try self.coordinatedReadString(at: fileURL)
      }

    case "writeSyncFile":
      guard let fileName = args["fileName"] as? String,
            let content = args["content"] as? String else {
        result(FlutterError(code: "BAD_ARGS", message: "Missing fileName or content", details: nil))
        return
      }
      let bookmarkBase64 = args["bookmark"] as? String
      withResolvedRoot(bookmarkBase64: bookmarkBase64, result: result) { rootURL in
        try FileManager.default.createDirectory(at: rootURL, withIntermediateDirectories: true)
        let fileURL = rootURL.appendingPathComponent(fileName)
        try self.coordinatedWrite(data: Data(content.utf8), to: fileURL)
        return true
      }

    case "listPhotos":
      let bookmarkBase64 = args["bookmark"] as? String
      withResolvedRoot(bookmarkBase64: bookmarkBase64, result: result) { rootURL in
        let photosDir = rootURL.appendingPathComponent("bike_photos", isDirectory: true)
        guard FileManager.default.fileExists(atPath: photosDir.path) else {
          return [String]()
        }
        let items = try FileManager.default.contentsOfDirectory(atPath: photosDir.path)
        return items.filter { !$0.hasPrefix(".") }
      }

    case "readPhoto":
      guard let fileName = args["fileName"] as? String else {
        result(FlutterError(code: "BAD_ARGS", message: "Missing fileName", details: nil))
        return
      }
      let bookmarkBase64 = args["bookmark"] as? String
      withResolvedRoot(bookmarkBase64: bookmarkBase64, result: result) { rootURL in
        let fileURL = rootURL
          .appendingPathComponent("bike_photos", isDirectory: true)
          .appendingPathComponent((fileName as NSString).lastPathComponent)
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
          return nil
        }
        let data = try self.coordinatedReadData(at: fileURL)
        return FlutterStandardTypedData(bytes: data)
      }

    case "writePhoto":
      guard let fileName = args["fileName"] as? String,
            let typedData = args["bytes"] as? FlutterStandardTypedData else {
        result(FlutterError(code: "BAD_ARGS", message: "Missing fileName or bytes", details: nil))
        return
      }
      let bookmarkBase64 = args["bookmark"] as? String
      withResolvedRoot(bookmarkBase64: bookmarkBase64, result: result) { rootURL in
        let photosDir = rootURL.appendingPathComponent("bike_photos", isDirectory: true)
        try FileManager.default.createDirectory(at: photosDir, withIntermediateDirectories: true)
        let fileURL = photosDir.appendingPathComponent((fileName as NSString).lastPathComponent)
        try self.coordinatedWrite(data: typedData.data, to: fileURL)
        return true
      }

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func nativeUbiquityDocumentsURL() -> URL? {
    return FileManager.default
      .url(forUbiquityContainerIdentifier: nil)?
      .appendingPathComponent("Documents", isDirectory: true)
  }

  private func withResolvedRoot(
    bookmarkBase64: String?,
    result: @escaping FlutterResult,
    action: @escaping (URL) throws -> Any?
  ) {
    DispatchQueue.global(qos: .userInitiated).async {
      // 1. Prefer native iCloud Ubiquity Container when signed with iCloud capability
      if let nativeURL = self.nativeUbiquityDocumentsURL() {
        do {
          let output = try action(nativeURL)
          DispatchQueue.main.async { result(output) }
        } catch {
          DispatchQueue.main.async {
            result(FlutterError(code: "ICLOUD_IO", message: error.localizedDescription, details: nil))
          }
        }
        return
      }

      // 2. Fall back to persisted security-scoped iCloud Drive folder bookmark
      guard let bookmarkBase64 = bookmarkBase64,
            let bookmarkData = Data(base64Encoded: bookmarkBase64) else {
        DispatchQueue.main.async {
          result(
            FlutterError(
              code: "ICLOUD_NOT_CONNECTED",
              message: "Connect an iCloud Drive folder in Settings or enable Apple iCloud signing in Xcode.",
              details: nil
            )
          )
        }
        return
      }

      var isStale = false
      do {
        let folderURL = try URL(
          resolvingBookmarkData: bookmarkData,
          options: [.withSecurityScope],
          relativeTo: nil,
          bookmarkDataIsStale: &isStale
        )
        let started = folderURL.startAccessingSecurityScopedResource()
        defer {
          if started {
            folderURL.stopAccessingSecurityScopedResource()
          }
        }
        let output = try action(folderURL)
        DispatchQueue.main.async { result(output) }
      } catch {
        DispatchQueue.main.async {
          result(FlutterError(code: "ICLOUD_BOOKMARK_IO", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  private func coordinatedReadData(at url: URL) throws -> Data {
    var coordinatorError: NSError?
    var readData: Data?
    var innerError: Error?

    let coordinator = NSFileCoordinator(filePresenter: nil)
    coordinator.coordinate(readingItemAt: url, options: [], error: &coordinatorError) { readURL in
      do {
        readData = try Data(contentsOf: readURL)
      } catch {
        innerError = error
      }
    }
    if let err = coordinatorError { throw err }
    if let err = innerError { throw err }
    return readData ?? Data()
  }

  private func coordinatedReadString(at url: URL) throws -> String {
    let data = try coordinatedReadData(at: url)
    return String(decoding: data, as: UTF8.self)
  }

  private func coordinatedWrite(data: Data, to url: URL) throws {
    var coordinatorError: NSError?
    var innerError: Error?

    let coordinator = NSFileCoordinator(filePresenter: nil)
    coordinator.coordinate(writingItemAt: url, options: .forReplacing, error: &coordinatorError) { writeURL in
      do {
        try data.write(to: writeURL, options: .atomic)
      } catch {
        innerError = error
      }
    }
    if let err = coordinatorError { throw err }
    if let err = innerError { throw err }
  }
}

/// Zero-dependency native macOS notification & Dock badge bridge using Apple's
/// built-in UserNotifications framework.
final class MacNotificationsBridge: NSObject, UNUserNotificationCenterDelegate {
  private static var shared: MacNotificationsBridge?
  private var bellCache: [String: NSSound] = [:]
  private var currentBell: NSSound?

  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "com.bicycletracker/notifications",
      binaryMessenger: messenger
    )
    let bridge = MacNotificationsBridge()
    shared = bridge
    if Bundle.main.bundleIdentifier != nil {
      UNUserNotificationCenter.current().delegate = bridge
    }
    channel.setMethodCallHandler { call, result in
      bridge.handle(call: call, result: result)
    }
  }

  private func playBell(style: String) {
    DispatchQueue.main.async {
      let key = style.isEmpty ? "classic" : style
      let sound: NSSound?
      if let cached = self.bellCache[key] {
        sound = cached
      } else {
        let wav = BikeBarBellSynthesizer.makeBellWAV(styleKey: key)
        if let created = NSSound(data: wav) {
          self.bellCache[key] = created
          sound = created
        } else {
          sound = nil
        }
      }
      self.currentBell?.stop()
      if let bell = sound {
        bell.stop()
        bell.play()
        self.currentBell = bell
      } else {
        NSSound.beep()
      }
    }
  }

  private func handle(call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]

    switch call.method {
    case "requestPermission":
      guard Bundle.main.bundleIdentifier != nil else {
        result(false)
        return
      }
      UNUserNotificationCenter.current().requestAuthorization(
        options: [.alert, .sound, .badge]
      ) { granted, _ in
        DispatchQueue.main.async {
          result(granted)
        }
      }

    case "playBellSound":
      let style = (args["style"] as? String) ?? "classic"
      if style != "silent" {
        playBell(style: style)
      }
      result(nil)

    case "showNotification":
      guard Bundle.main.bundleIdentifier != nil else {
        result(nil)
        return
      }
      let id = (args["id"] as? String) ?? UUID().uuidString
      let title = (args["title"] as? String) ?? "VeloTracker"
      let subtitle = (args["subtitle"] as? String) ?? ""
      let body = (args["body"] as? String) ?? ""
      let bellStyle = args["bellStyle"] as? String

      let content = UNMutableNotificationContent()
      content.title = title
      if !subtitle.isEmpty {
        content.subtitle = subtitle
      }
      content.body = body
      if let style = bellStyle, !style.isEmpty {
        // Suppress macOS default chime when using a BikeBar bicycle bell (or muted).
        content.sound = nil
        if style != "silent" {
          playBell(style: style)
        }
      } else {
        content.sound = .default
      }

      let request = UNNotificationRequest(identifier: id, content: content, trigger: nil)
      UNUserNotificationCenter.current().add(request) { error in
        DispatchQueue.main.async {
          if let error = error {
            result(FlutterError(code: "NOTIF_ERR", message: error.localizedDescription, details: nil))
          } else {
            result(nil)
          }
        }
      }

    case "setDockBadge":
      let count = (args["count"] as? Int) ?? 0
      DispatchQueue.main.async {
        NSApplication.shared.dockTile.badgeLabel = count > 0 ? "\(count)" : nil
        result(nil)
      }

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if #available(macOS 11.0, *) {
      completionHandler([.banner, .sound, .list])
    } else {
      completionHandler([.alert, .sound])
    }
  }
}

/// 1:1 port of Mac BikeBar's damped complex-oscillator bicycle bell synthesizer.
private enum BikeBarBellSynthesizer {
  private struct BellPartial {
    let freq: Double
    let level: Double
    let decay: Double
  }

  private struct BellStrike {
    let startTime: Double
    let gain: Double
    let attackTime: Double
    let partials: [BellPartial]
  }

  private static func bellRecipe(for styleKey: String) -> (duration: Double, strikes: [BellStrike]) {
    switch styleKey {
    case "road":
      let f = 3_150.0
      let partials = [
        BellPartial(freq: f * 1.00, level: 1.00, decay: 2.3),
        BellPartial(freq: f * 2.76, level: 0.38, decay: 4.0),
        BellPartial(freq: f * 4.55, level: 0.18, decay: 6.5),
        BellPartial(freq: f * 5.40, level: 0.10, decay: 9.0),
      ]
      return (1.6, [
        BellStrike(startTime: 0.00, gain: 0.72, attackTime: 0.0015, partials: partials),
        BellStrike(startTime: 0.13, gain: 0.58, attackTime: 0.0015, partials: partials),
      ])

    case "mtb":
      let f = 1_480.0
      let partials = [
        BellPartial(freq: f * 1.000, level: 1.00, decay: 4.8),
        BellPartial(freq: f * 1.013, level: 0.55, decay: 5.2),
        BellPartial(freq: f * 2.180, level: 0.45, decay: 7.5),
        BellPartial(freq: f * 3.450, level: 0.28, decay: 11.0),
        BellPartial(freq: f * 5.100, level: 0.14, decay: 16.0),
      ]
      return (1.2, [
        BellStrike(startTime: 0.00, gain: 0.78, attackTime: 0.0015, partials: partials),
        BellStrike(startTime: 0.11, gain: 0.68, attackTime: 0.0015, partials: partials),
      ])

    case "longTailCargo":
      func bigDome(_ f: Double) -> [BellPartial] {
        [
          BellPartial(freq: f * 1.00, level: 1.00, decay: 2.7),
          BellPartial(freq: f * 2.76, level: 0.42, decay: 4.8),
          BellPartial(freq: f * 5.20, level: 0.18, decay: 8.5),
        ]
      }
      return (1.65, [
        BellStrike(startTime: 0.00, gain: 0.78, attackTime: 0.0025, partials: bigDome(1_046.5)),
        BellStrike(startTime: 0.23, gain: 0.80, attackTime: 0.0025, partials: bigDome(830.6)),
      ])

    case "univegaGranTurismo":
      let f = 1_880.0
      let partials = [
        BellPartial(freq: f * 1.00, level: 1.00, decay: 3.0),
        BellPartial(freq: f * 2.71, level: 0.46, decay: 4.6),
        BellPartial(freq: f * 4.90, level: 0.20, decay: 7.2),
        BellPartial(freq: f * 7.80, level: 0.09, decay: 10.5),
      ]
      return (1.5, [
        BellStrike(startTime: 0.00, gain: 0.76, attackTime: 0.002, partials: partials),
        BellStrike(startTime: 0.18, gain: 0.66, attackTime: 0.002, partials: partials),
      ])

    case "tarranT1Pro":
      func smartChime(_ f: Double) -> [BellPartial] {
        [
          BellPartial(freq: f * 1.00, level: 1.00, decay: 3.2),
          BellPartial(freq: f * 2.00, level: 0.35, decay: 5.5),
          BellPartial(freq: f * 3.00, level: 0.14, decay: 8.5),
          BellPartial(freq: f * 4.02, level: 0.08, decay: 11.0),
        ]
      }
      return (1.35, [
        BellStrike(startTime: 0.00, gain: 0.72, attackTime: 0.004, partials: smartChime(1_318.5)),
        BellStrike(startTime: 0.12, gain: 0.78, attackTime: 0.004, partials: smartChime(1_975.5)),
      ])

    default: // "classic"
      let f = 2_350.0
      return (1.4, [
        BellStrike(startTime: 0.0, gain: 0.80, attackTime: 0.002, partials: [
          BellPartial(freq: f * 1.00, level: 1.00, decay: 3.5),
          BellPartial(freq: f * 2.76, level: 0.50, decay: 5.0),
          BellPartial(freq: f * 5.40, level: 0.25, decay: 8.0),
          BellPartial(freq: f * 8.93, level: 0.12, decay: 12.0),
        ]),
      ])
    }
  }

  static func makeBellWAV(styleKey: String) -> Data {
    let sampleRate = 44_100.0
    let dt = 1.0 / sampleRate
    let recipe = bellRecipe(for: styleKey)
    let count = Int(sampleRate * recipe.duration)
    let pcmBytes = count * 2

    var mix = [Double](repeating: 0.0, count: count)

    for strike in recipe.strikes {
      let startIdx = Int(strike.startTime * sampleRate)
      guard startIdx < count else { continue }

      let totalLevel = strike.partials.reduce(0.0) { $0 + $1.level }
      guard totalLevel > 0 else { continue }
      let strikeScale = strike.gain / totalLevel
      let attackSamples = max(1.0, strike.attackTime * sampleRate)

      for partial in strike.partials {
        let r = exp(-partial.decay * dt)
        let w = 2.0 * .pi * partial.freq * dt
        let dr = r * cos(w)
        let di = r * sin(w)

        var re = partial.level * strikeScale
        var im = 0.0

        for n in startIdx..<count {
          let local = n - startIdx
          let env = local < Int(attackSamples) ? (Double(local) / attackSamples) : 1.0
          mix[n] += im * env

          let nextRe = re * dr - im * di
          im = re * di + im * dr
          re = nextRe
        }
      }
    }

    let releaseSamples = Int(0.05 * sampleRate)
    let releaseStart = max(0, count - releaseSamples)
    var peak = 0.0
    for n in 0..<count {
      if n >= releaseStart {
        mix[n] *= Double(count - n) / Double(releaseSamples)
      }
      let a = abs(mix[n])
      if a > peak { peak = a }
    }
    let norm = peak > 0.82 ? (0.82 / peak) : 1.0

    var wav = Data(count: 44 + pcmBytes)
    wav.withUnsafeMutableBytes { raw in
      guard let base = raw.baseAddress else { return }

      @inline(__always)
      func writeASCII(_ offset: Int, _ s: StaticString) {
        s.withUTF8Buffer { buf in
          base.advanced(by: offset).copyMemory(from: buf.baseAddress!, byteCount: buf.count)
        }
      }
      @inline(__always)
      func writeU32(_ offset: Int, _ value: UInt32) {
        var le = value.littleEndian
        withUnsafeBytes(of: &le) { base.advanced(by: offset).copyMemory(from: $0.baseAddress!, byteCount: 4) }
      }
      @inline(__always)
      func writeU16(_ offset: Int, _ value: UInt16) {
        var le = value.littleEndian
        withUnsafeBytes(of: &le) { base.advanced(by: offset).copyMemory(from: $0.baseAddress!, byteCount: 2) }
      }

      writeASCII(0, "RIFF")
      writeU32(4, UInt32(36 + pcmBytes))
      writeASCII(8, "WAVE")
      writeASCII(12, "fmt ")
      writeU32(16, 16)
      writeU16(20, 1)
      writeU16(22, 1)
      writeU32(24, UInt32(sampleRate))
      writeU32(28, UInt32(sampleRate) * 2)
      writeU16(32, 2)
      writeU16(34, 16)
      writeASCII(36, "data")
      writeU32(40, UInt32(pcmBytes))

      let samples = base.advanced(by: 44).bindMemory(to: Int16.self, capacity: count)
      let maxInt16 = Double(Int16.max)
      for n in 0..<count {
        let v = max(-1.0, min(1.0, mix[n] * norm))
        samples[n] = Int16(v * maxInt16).littleEndian
      }
    }

    return wav
  }
}
