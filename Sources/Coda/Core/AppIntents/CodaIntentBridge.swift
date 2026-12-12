import Foundation

#if os(iOS)
/// Public entry points for the App Intents that live in the thin iOS app
/// target. `PlayerService` is internal to CodaCore, so Shortcuts can only reach
/// the player through this bridge.
@MainActor
public enum CodaIntentBridge {
    public static var isPlaying: Bool {
        PlayerService.shared.isPlaying
    }

    public static var hasCurrentTrack: Bool {
        PlayerService.shared.hasCurrentTrack
    }

    /// Continues whatever the player last held. Returns false when there is
    /// nothing to resume, which the intent reports back to Shortcuts.
    @discardableResult
    public static func play() -> Bool {
        let player = PlayerService.shared
        guard player.hasCurrentTrack else { return false }
        if !player.isPlaying { player.togglePlayPause() }
        return true
    }

    @discardableResult
    public static func pause() -> Bool {
        let player = PlayerService.shared
        guard player.hasCurrentTrack else { return false }
        if player.isPlaying { player.togglePlayPause() }
        return true
    }

    @discardableResult
    public static func toggle() -> Bool {
        let player = PlayerService.shared
        guard player.hasCurrentTrack else { return false }
        player.togglePlayPause()
        return true
    }
}
#endif