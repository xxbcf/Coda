import SwiftUI
import AppIntents
import CodaCore

@main
struct CodaIOSApp: App {
    @UIApplicationDelegateAdaptor(DownloadAppDelegate.self) private var downloadDelegate
    var body: some Scene {
        WindowGroup {
            IOSMainWindow()
        }
    }
}

final class DownloadAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        RunLog.recordLaunch()
        PerformanceMonitor.shared.start()
        ShakeOrientationController.shared.activate()
        return true
    }

    func application(_ application: UIApplication, handleEventsForBackgroundURLSession identifier: String,
                     completionHandler: @escaping () -> Void) {
        OfflineDownloadEvents.handleBackgroundSession(identifier: identifier, completion: completionHandler)
    }

    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        ShakeOrientationController.supportedOrientations
    }
}

// MARK: - CarPlay

import CarPlay
import UIKit

/// CarPlay template scene delegate — instantiated automatically by UIApplicationSceneManifest in Info.plist.
/// It just forwards the connect/disconnect callbacks into `CarPlayConnector` inside CodaCore;
/// the app target itself stays as a thin bridge and owns no CarPlay logic of its own.
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {}

extension CarPlaySceneDelegate {
    func templateApplicationScene(
        _ scene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        CarPlayConnector.shared.didConnect(
            interfaceController: interfaceController,
            window: scene.carWindow
        )
    }

    func templateApplicationScene(
        _ scene: CPTemplateApplicationScene,
        didDisconnect interfaceController: CPInterfaceController
    ) {
        CarPlayConnector.shared.didDisconnect()
    }
}

// MARK: - App Intents (Shortcuts)

struct CodaPlayIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "播放"
    static let description = IntentDescription("继续播放 Coda 里当前这首歌。")
    static let openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        await MainActor.run { CodaIntentBridge.play() }
        return .result()
    }
}

struct CodaPauseIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "暂停"
    static let description = IntentDescription("暂停 Coda 正在播放的歌。")
    static let openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        await MainActor.run { CodaIntentBridge.pause() }
        return .result()
    }
}

struct CodaPlayPauseIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "播放/暂停"
    static let description = IntentDescription("在 Coda 里切换播放与暂停。")
    static let openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        await MainActor.run { CodaIntentBridge.toggle() }
        return .result()
    }
}

struct CodaPlayLikedIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "播放我喜欢的音乐"
    static let description = IntentDescription("不打开 Coda，直接在后台播放「我喜欢的音乐」整个列表。")
    static let openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        do {
            try await CodaIntentBridge.playLikedSongs()
            return .result(dialog: "正在播放我喜欢的音乐")
        } catch {
            return .result(dialog: "\(error.localizedDescription)")
        }
    }
}

struct CodaPlayDailyIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "播放每日推荐"
    static let description = IntentDescription("不打开 Coda，直接在后台播放今天的「每日推荐」。")
    static let openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        do {
            try await CodaIntentBridge.playDailySongs()
            return .result(dialog: "正在播放每日推荐")
        } catch {
            return .result(dialog: "\(error.localizedDescription)")
        }
    }
}

struct CodaPlayRadioIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "播放猜你喜欢"
    static let description = IntentDescription("不打开 Coda，直接在后台开始「猜你喜欢」：按听过的歌一直推荐下去（私人漫游）。")
    static let openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        do {
            try await CodaIntentBridge.playRadio()
            return .result(dialog: "正在播放猜你喜欢")
        } catch {
            return .result(dialog: "\(error.localizedDescription)")
        }
    }
}

struct CodaAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: CodaPlayIntent(), phrases: ["用 \(.applicationName) 播放"],
                    shortTitle: "播放", systemImageName: "play.fill")
        AppShortcut(intent: CodaPauseIntent(), phrases: ["用 \(.applicationName) 暂停"],
                    shortTitle: "暂停", systemImageName: "pause.fill")
        AppShortcut(intent: CodaPlayPauseIntent(), phrases: ["用 \(.applicationName) 播放暂停"],
                    shortTitle: "播放/暂停", systemImageName: "playpause.fill")
        AppShortcut(intent: CodaPlayLikedIntent(), phrases: ["用 \(.applicationName) 播放我喜欢的音乐"],
                    shortTitle: "我喜欢的音乐", systemImageName: "heart.fill")
        AppShortcut(intent: CodaPlayDailyIntent(), phrases: ["用 \(.applicationName) 播放每日推荐"],
                    shortTitle: "每日推荐", systemImageName: "calendar")
        AppShortcut(intent: CodaPlayRadioIntent(), phrases: ["用 \(.applicationName) 播放猜你喜欢"],
                    shortTitle: "猜你喜欢", systemImageName: "sparkles")
    }
}