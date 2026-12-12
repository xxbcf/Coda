import SwiftUI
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

// MARK: - Shortcuts / App Intents

import AppIntents

/// Playback actions Shortcuts can see and call. This is the piece that lets a
/// "When Bluetooth connects" / "When CarPlay connects" automation resume Coda
/// without the user opening the app first. `AudioPlaybackIntent` marks the
/// intent as audio-session work, so the system runs it in the background.
struct CodaPlayIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "播放"
    static let description = IntentDescription("让 Coda 继续播放上次的歌曲，供快捷指令与车载自动化调用。")

    func perform() async throws -> some IntentResult {
        _ = await MainActor.run { CodaIntentBridge.play() }
        return .result()
    }
}

struct CodaPauseIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "暂停"
    static let description = IntentDescription("暂停 Coda 正在播放的音乐。")

    func perform() async throws -> some IntentResult {
        _ = await MainActor.run { CodaIntentBridge.pause() }
        return .result()
    }
}

struct CodaPlayPauseIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "播放暂停"
    static let description = IntentDescription("在播放与暂停之间切换 Coda。")

    func perform() async throws -> some IntentResult {
        _ = await MainActor.run { CodaIntentBridge.toggle() }
        return .result()
    }
}

/// Registers the intents as Siri / Spotlight phrases so they also show up in
/// the Shortcuts action list under Coda.
struct CodaAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        [
            AppShortcut(
                intent: CodaPlayIntent(),
                phrases: ["用 \(.applicationName) 播放", "用 \(.applicationName) 继续播放"],
                shortTitle: "播放",
                systemImageName: "play.fill"
            ),
            AppShortcut(
                intent: CodaPauseIntent(),
                phrases: ["用 \(.applicationName) 暂停"],
                shortTitle: "暂停",
                systemImageName: "pause.fill"
            ),
            AppShortcut(
                intent: CodaPlayPauseIntent(),
                phrases: ["用 \(.applicationName) 播放暂停"],
                shortTitle: "播放/暂停",
                systemImageName: "playpause.fill"
            ),
        ]
    }
}
