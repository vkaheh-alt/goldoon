// کدهای بومی گلدون برای آیفون. tools/setup_ios.py این فایل را به ته AppDelegate.swift اضافه می‌کند
// (تا لازم نباشد فایل جدید به پروژه‌ی Xcode اضافه شود) و GoldoonNative.register را کنار افزونه‌ها صدا می‌زند.
//
// همان کانال‌های اندروید:
//  - goldoon/native: lightInfo، scheduleIosReminders، takeLaunchAction
//  - goldoon/light: آیفون اجازه‌ی خواندن سنسور نور را نمی‌دهد؛ چیزی نمی‌فرستد
//  - goldoon/cameraLux: تخمین لوکس از نوردهی خودکار دوربین پشت (همان فرمول اندروید)

import AVFoundation
import UserNotifications

class GoldoonNative: NSObject, FlutterPlugin {
  static let launchKey = "goldoon_launch_action"
  static let category = "GOLDOON_DUE"
  static let idPrefix = "goldoon-due-"

  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "GoldoonNative") else { return }
    register(with: registrar)
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let instance = GoldoonNative()
    let messenger = registrar.messenger()
    let channel = FlutterMethodChannel(name: "goldoon/native", binaryMessenger: messenger)
    registrar.addMethodCallDelegate(instance, channel: channel)
    registrar.addApplicationDelegate(instance)
    FlutterEventChannel(name: "goldoon/light", binaryMessenger: messenger).setStreamHandler(NoLightSensor())
    FlutterEventChannel(name: "goldoon/cameraLux", binaryMessenger: messenger).setStreamHandler(CameraLux())

    let center = UNUserNotificationCenter.current()
    let check = UNNotificationAction(identifier: "check", title: "چک می‌کنم", options: [.foreground])
    let snooze = UNNotificationAction(identifier: "snooze", title: "فردا", options: [])
    center.setNotificationCategories([
      UNNotificationCategory(identifier: category, actions: [check, snooze], intentIdentifiers: [], options: [])
    ])
    // FlutterAppDelegate پیام‌های اعلان را به افزونه‌هایی که addApplicationDelegate شده‌اند می‌رساند
    if center.delegate == nil, let d = UIApplication.shared.delegate as? UNUserNotificationCenterDelegate {
      center.delegate = d
    }
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "lightInfo":
      result(["available": false, "maxRange": 0.0])
    case "scheduleReminders":
      // روی آیفون برنامه‌ی اعلان‌ها را خود فلاتر با scheduleIosReminders می‌فرستد
      result(nil)
    case "scheduleIosReminders":
      let items = (call.arguments as? [[String: Any]]) ?? []
      schedule(items)
      result(nil)
    case "takeLaunchAction":
      let d = UserDefaults.standard
      let a = d.string(forKey: GoldoonNative.launchKey)
      d.removeObject(forKey: GoldoonNative.launchKey)
      result(a)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// همه‌ی اعلان‌های قبلی گلدون پاک و برنامه‌ی تازه جایگزین می‌شود (آیفون حداکثر ۶۴ اعلان در صف نگه می‌دارد).
  private func schedule(_ items: [[String: Any]]) {
    let center = UNUserNotificationCenter.current()
    center.getPendingNotificationRequests { pending in
      let old = pending.map(\.identifier).filter { $0.hasPrefix(GoldoonNative.idPrefix) }
      center.removePendingNotificationRequests(withIdentifiers: old)
      for (i, item) in items.prefix(30).enumerated() {
        guard let at = item["at"] as? NSNumber,
              let title = item["title"] as? String,
              let body = item["body"] as? String else { continue }
        let date = Date(timeIntervalSince1970: at.doubleValue / 1000)
        if date <= Date() { continue }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.categoryIdentifier = GoldoonNative.category
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        center.add(UNNotificationRequest(identifier: "\(GoldoonNative.idPrefix)\(i)", content: content, trigger: trigger))
      }
    }
  }

  // دکمه‌های اعلان: «چک می‌کنم» اپ را باز می‌کند؛ «فردا» بدون باز کردن اپ ثبت می‌شود و دفعه‌ی بعد اعمال می‌شود.
  // FlutterAppDelegate این‌ها را به افزونه‌ها می‌رساند؛ فقط اعلان‌های خود گلدون جواب داده می‌شوند.
  func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                              withCompletionHandler completionHandler: @escaping () -> Void) {
    guard response.notification.request.content.categoryIdentifier == GoldoonNative.category else { return }
    switch response.actionIdentifier {
    case "check": UserDefaults.standard.set("check", forKey: GoldoonNative.launchKey)
    case "snooze": UserDefaults.standard.set("snooze", forKey: GoldoonNative.launchKey)
    default: break
    }
    completionHandler()
  }

  /// وقتی اپ باز است هم اعلان دیده شود
  func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                              withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
    guard notification.request.content.categoryIdentifier == GoldoonNative.category else { return }
    if #available(iOS 14.0, *) {
      completionHandler([.banner, .sound])
    } else {
      completionHandler([.alert, .sound])
    }
  }
}

/// آیفون سنسور نور را در اختیار اپ‌ها نمی‌گذارد
class NoLightSensor: NSObject, FlutterStreamHandler {
  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? { nil }
  func onCancel(withArguments arguments: Any?) -> FlutterError? { nil }
}

/// لوکس تقریبی از نوردهی خودکار دوربین پشت: EV100 = log2(N²/t) − log2(ISO/100) ، lux ≈ 2.5 × 2^EV100
class CameraLux: NSObject, FlutterStreamHandler, AVCaptureVideoDataOutputSampleBufferDelegate {
  private var session: AVCaptureSession?
  private var device: AVCaptureDevice?
  private var sink: FlutterEventSink?
  private var lastSent = Date.distantPast
  private let queue = DispatchQueue(label: "goldoon.camera.lux")

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    guard AVCaptureDevice.authorizationStatus(for: .video) == .authorized else {
      return FlutterError(code: "NO_PERMISSION", message: "اجازه‌ی دوربین داده نشده", details: nil)
    }
    guard let cam = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
          let input = try? AVCaptureDeviceInput(device: cam) else {
      return FlutterError(code: "NO_CAMERA", message: "دوربینی پیدا نشد", details: nil)
    }
    sink = events
    device = cam
    let s = AVCaptureSession()
    s.sessionPreset = .low
    if s.canAddInput(input) { s.addInput(input) }
    let out = AVCaptureVideoDataOutput()
    out.alwaysDiscardsLateVideoFrames = true
    out.setSampleBufferDelegate(self, queue: queue)
    if s.canAddOutput(out) { s.addOutput(out) }
    session = s
    queue.async { s.startRunning() }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    let s = session
    queue.async { s?.stopRunning() }
    session = nil
    device = nil
    sink = nil
    return nil
  }

  func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
    guard let d = device else { return }
    let now = Date()
    if now.timeIntervalSince(lastSent) < 0.3 { return }
    lastSent = now
    let t = CMTimeGetSeconds(d.exposureDuration)
    let iso = Double(d.iso)
    let n = Double(d.lensAperture)
    guard t > 0, iso > 0, n > 0 else { return }
    let ev100 = log2(n * n / t) - log2(iso / 100.0)
    let lux = 2.5 * pow(2.0, ev100)
    DispatchQueue.main.async { [weak self] in self?.sink?(lux) }
  }
}
