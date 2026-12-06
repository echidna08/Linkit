import Flutter
import UIKit
import UserNotifications
import WidgetKit

@main
@objc class AppDelegate: FlutterAppDelegate {
    private let channelName = "app.linkdrop/share"
    private let appGroupId = "group.com.linkdrop.app"
    
    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        // 알림 권한 요청
        UNUserNotificationCenter.current().delegate = self
        
        GeneratedPluginRegistrant.register(with: self)
        
        // Method Channel 설정
        if let controller = window?.rootViewController as? FlutterViewController {
            let channel = FlutterMethodChannel(name: channelName, binaryMessenger: controller.binaryMessenger)
            
            channel.setMethodCallHandler { [weak self] (call, result) in
                guard let self = self else { return }
                
                switch call.method {
                case "getSharedData":
                    self.getSharedData(result: result)
                case "clearSharedData":
                    self.clearSharedData(result: result)
                case "saveFolders":
                    if let args = call.arguments as? [String: Any],
                       let folders = args["folders"] as? [[String: Any]] {
                        self.saveFolders(folders: folders, result: result)
                    } else {
                        result(FlutterError(code: "INVALID_ARGS", message: "Invalid arguments", details: nil))
                    }
                case "getPendingNewFolders":
                    self.getPendingNewFolders(result: result)
                case "clearPendingNewFolders":
                    self.clearPendingNewFolders(result: result)
                case "saveRecentLinks":
                    if let args = call.arguments as? [String: Any],
                       let links = args["links"] as? [[String: Any]] {
                        self.saveRecentLinks(links: links, result: result)
                    } else {
                        result(FlutterError(code: "INVALID_ARGS", message: "Invalid arguments", details: nil))
                    }
                default:
                    result(FlutterMethodNotImplemented)
                }
            }
        }
        
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }
    
    private func getSharedData(result: @escaping FlutterResult) {
        guard let userDefaults = UserDefaults(suiteName: appGroupId) else {
            result(nil)
            return
        }
        
        // 공유된 데이터 확인
        if let sharedData = userDefaults.dictionary(forKey: "sharedData") {
            result(sharedData)
        } else if let sharedText = userDefaults.string(forKey: "sharedText"), !sharedText.isEmpty {
            // 레거시 지원
            result(["type": "url", "data": sharedText])
        } else {
            result(nil)
        }
    }
    
    private func clearSharedData(result: @escaping FlutterResult) {
        guard let userDefaults = UserDefaults(suiteName: appGroupId) else {
            result(nil)
            return
        }
        
        userDefaults.removeObject(forKey: "sharedData")
        userDefaults.removeObject(forKey: "sharedText")
        userDefaults.synchronize()
        result(nil)
    }
    
    private func getPendingNewFolders(result: @escaping FlutterResult) {
        guard let userDefaults = UserDefaults(suiteName: appGroupId) else {
            result(nil)
            return
        }
        let pending = userDefaults.array(forKey: "pendingNewFolders") as? [[String: Any]]
        result(pending)
    }
    
    private func clearPendingNewFolders(result: @escaping FlutterResult) {
        guard let userDefaults = UserDefaults(suiteName: appGroupId) else {
            result(nil)
            return
        }
        userDefaults.removeObject(forKey: "pendingNewFolders")
        userDefaults.synchronize()
        result(nil)
    }
    
    private func saveFolders(folders: [[String: Any]], result: @escaping FlutterResult) {
        guard let userDefaults = UserDefaults(suiteName: appGroupId) else {
            result(FlutterError(code: "NO_APP_GROUP", message: "App Group not available", details: nil))
            return
        }

        userDefaults.set(folders, forKey: "folders")
        userDefaults.synchronize()
        result(nil)
    }

    /// 홈 화면 위젯용 최근 링크 스냅샷 저장 + 위젯 타임라인 갱신
    private func saveRecentLinks(links: [[String: Any]], result: @escaping FlutterResult) {
        guard let userDefaults = UserDefaults(suiteName: appGroupId) else {
            result(FlutterError(code: "NO_APP_GROUP", message: "App Group not available", details: nil))
            return
        }

        userDefaults.set(links, forKey: "recentLinks")
        userDefaults.synchronize()

        if #available(iOS 14.0, *) {
            WidgetCenter.shared.reloadAllTimelines()
        }
        result(nil)
    }
}
