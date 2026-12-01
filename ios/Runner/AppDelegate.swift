import Flutter
import UIKit
#if canImport(DeclaredAgeRange)
import DeclaredAgeRange
#endif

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
    let channel = FlutterMethodChannel(
      name: "aprovaura/age_signals",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { call, result in
      if call.method == "read" {
        AgeSignalsBridge.read(result)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

/// Apple Declared Age Range (iOS 26+). Responde sempre um mapa {status: shared | not_shared | unavailable,
/// lower, upper (inclusivos)}. Qualquer falha, iOS < 26 ou SDK sem o framework vira "unavailable": o Dart
/// nunca bloqueia por isso. Exige a capability "Declared Age Range" no target (ver docs/release/AGE_SIGNALS.md);
/// sem ela a chamada falha e cai em "unavailable".
enum AgeSignalsBridge {
  static func read(_ result: @escaping FlutterResult) {
    #if canImport(DeclaredAgeRange)
    if #available(iOS 26.0, *) {
      guard let viewController = topViewController() else {
        result(["status": "unavailable"])
        return
      }
      Task { @MainActor in
        do {
          // Faixas pedidas: <13, 13-15, 16-17, 18+. O sistema pode devolver as faixas exigidas por lei.
          let response = try await AgeRangeService.shared.requestAgeRange(
            ageGates: 13, 16, 18, in: viewController)
          switch response {
          case .sharing(let range):
            // upperBound da Apple e o proximo portao (exclusivo): converte para inclusivo.
            let lower = range.lowerBound ?? 0
            let upper: Int? = range.upperBound.map { $0 - 1 }
            result(["status": "shared", "lower": lower, "upper": upper as Any])
          case .declinedSharing:
            result(["status": "not_shared"])
          @unknown default:
            result(["status": "unavailable"])
          }
        } catch {
          result(["status": "unavailable"])
        }
      }
      return
    }
    #endif
    result(["status": "unavailable"])
  }

  private static func topViewController() -> UIViewController? {
    let scene = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .first { $0.activationState == .foregroundActive }
    var top = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController
    while let presented = top?.presentedViewController { top = presented }
    return top
  }
}
