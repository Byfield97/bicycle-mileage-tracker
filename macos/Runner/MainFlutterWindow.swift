import Cocoa
import FlutterMacOS
import UserNotifications

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController
    self.title = "Bicycle Mileage Tracker"
    self.minSize = NSSize(width: 900, height: 620)
    self.setContentSize(NSSize(width: 1240, height: 820))
    self.center()

    RegisterGeneratedPlugins(registry: flutterViewController)
    MacICloudSyncBridge.register(with: flutterViewController.engine.binaryMessenger)
    MacNotificationsBridge.register(with: flutterViewController.engine.binaryMessenger)

    super.awakeFromNib()
    self.title = "Bicycle Mileage Tracker"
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

    case "showNotification":
      guard Bundle.main.bundleIdentifier != nil else {
        result(nil)
        return
      }
      let id = (args["id"] as? String) ?? UUID().uuidString
      let title = (args["title"] as? String) ?? "Bicycle Mileage Tracker"
      let subtitle = (args["subtitle"] as? String) ?? ""
      let body = (args["body"] as? String) ?? ""

      let content = UNMutableNotificationContent()
      content.title = title
      if !subtitle.isEmpty {
        content.subtitle = subtitle
      }
      content.body = body
      content.sound = .default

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
