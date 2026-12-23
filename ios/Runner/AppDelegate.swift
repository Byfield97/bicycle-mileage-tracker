import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    IOSICloudSyncBridge.register(with: engineBridge.applicationRegistrar.messenger())
  }
}

/// Native iOS bridge for Apple iCloud Ubiquity Container file sync, matching
/// the exact `com.bicycletracker/icloud` channel contract used by macOS.
final class IOSICloudSyncBridge {
  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "com.bicycletracker/icloud",
      binaryMessenger: messenger
    )
    let bridge = IOSICloudSyncBridge()
    channel.setMethodCallHandler { call, result in
      bridge.handle(call: call, result: result)
    }
  }

  private func handle(call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]

    switch call.method {
    case "checkNativeICloud":
      DispatchQueue.global(qos: .userInitiated).async {
        if let docsURL = self.ubiquityDocumentsURL() {
          DispatchQueue.main.async {
            result(["available": true, "path": docsURL.path])
          }
        } else {
          DispatchQueue.main.async {
            result(["available": false])
          }
        }
      }

    case "readSyncFile":
      guard let fileName = args["fileName"] as? String else {
        result(FlutterError(code: "BAD_ARGS", message: "Missing fileName", details: nil))
        return
      }
      withUbiquityRoot(result: result) { rootURL in
        let fileURL = rootURL.appendingPathComponent(fileName)
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        return try self.coordinatedReadString(at: fileURL)
      }

    case "writeSyncFile":
      guard let fileName = args["fileName"] as? String,
            let content = args["content"] as? String else {
        result(FlutterError(code: "BAD_ARGS", message: "Missing fileName or content", details: nil))
        return
      }
      withUbiquityRoot(result: result) { rootURL in
        try FileManager.default.createDirectory(at: rootURL, withIntermediateDirectories: true)
        let fileURL = rootURL.appendingPathComponent(fileName)
        try self.coordinatedWrite(data: Data(content.utf8), to: fileURL)
        return true
      }

    case "listPhotos":
      withUbiquityRoot(result: result) { rootURL in
        let photosDir = rootURL.appendingPathComponent("bike_photos", isDirectory: true)
        guard FileManager.default.fileExists(atPath: photosDir.path) else { return [String]() }
        return try FileManager.default.contentsOfDirectory(atPath: photosDir.path).filter { !$0.hasPrefix(".") }
      }

    case "readPhoto":
      guard let fileName = args["fileName"] as? String else {
        result(FlutterError(code: "BAD_ARGS", message: "Missing fileName", details: nil))
        return
      }
      withUbiquityRoot(result: result) { rootURL in
        let fileURL = rootURL
          .appendingPathComponent("bike_photos", isDirectory: true)
          .appendingPathComponent((fileName as NSString).lastPathComponent)
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        let data = try self.coordinatedReadData(at: fileURL)
        return FlutterStandardTypedData(bytes: data)
      }

    case "writePhoto":
      guard let fileName = args["fileName"] as? String,
            let typedData = args["bytes"] as? FlutterStandardTypedData else {
        result(FlutterError(code: "BAD_ARGS", message: "Missing fileName or bytes", details: nil))
        return
      }
      withUbiquityRoot(result: result) { rootURL in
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

  private func ubiquityDocumentsURL() -> URL? {
    return FileManager.default
      .url(forUbiquityContainerIdentifier: nil)?
      .appendingPathComponent("Documents", isDirectory: true)
  }

  private func withUbiquityRoot(
    result: @escaping FlutterResult,
    action: @escaping (URL) throws -> Any?
  ) {
    DispatchQueue.global(qos: .userInitiated).async {
      guard let rootURL = self.ubiquityDocumentsURL() else {
        DispatchQueue.main.async {
          result(FlutterError(code: "ICLOUD_UNAVAILABLE", message: "iCloud container not available on this device.", details: nil))
        }
        return
      }
      do {
        let output = try action(rootURL)
        DispatchQueue.main.async { result(output) }
      } catch {
        DispatchQueue.main.async {
          result(FlutterError(code: "ICLOUD_IO", message: error.localizedDescription, details: nil))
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
    return String(decoding: try coordinatedReadData(at: url), as: UTF8.self)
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
