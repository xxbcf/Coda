import Foundation

/// The app shell's doorway into playback.
///
/// `PlayerService` lives inside CodaCore and is not public, but the Shortcuts
/// actions are declared by the app target (App Intents metadata is compiled
/// there), so the two meet here.
@MainActor
public enum CodaIntentBridge {
    /// Why a shortcut could not start playing, in words the user reads.
    public enum BridgeError: LocalizedError {
        case notLoggedIn
        case noLikedList
        case emptyList

        public var errorDescription: String? {
            switch self {
            case .notLoggedIn: return String(localized: "还没有登录音乐账号，先在 Coda 里登录一次")
            case .noLikedList: return String(localized: "没找到「我喜欢的音乐」，打开 Coda 同步一下歌单再试")
            case .emptyList: return String(localized: "这个列表还没有歌，先在 Coda 里听几首")
            }
        }
    }

    public static var isPlaying: Bool {
        PlayerService.shared.isPlaying
    }

    public static var hasCurrentTrack: Bool {
        PlayerService.shared.hasCurrentTrack
    }

    public static func play() {
        guard PlayerService.shared.hasCurrentTrack else { return }
        if !PlayerService.shared.isPlaying { PlayerService.shared.togglePlayPause() }
    }

    public static func pause() {
        guard PlayerService.shared.hasCurrentTrack else { return }
        if PlayerService.shared.isPlaying { PlayerService.shared.togglePlayPause() }
    }

    public static func toggle() {
        guard PlayerService.shared.hasCurrentTrack else { return }
        PlayerService.shared.togglePlayPause()
    }

    // MARK: - Lists (Shortcuts start these in the background)

    /// 「我喜欢的音乐」：loads the list, then queues all of it and starts playing.
    public static func playLikedSongs() async throws {
        let account = AccountStore.shared
        guard account.isLoggedIn else { throw BridgeError.notLoggedIn }
        guard let summary = account.likedSongsPlaylist else { throw BridgeError.noLikedList }
        let content = PlaylistContent(playlistID: summary.id)
        await content.load(summary: summary)
        let tracks = content.orderedTracks
        guard !tracks.isEmpty else { throw BridgeError.emptyList }
        PlayerService.shared.play(tracks: tracks, source: .playlist(summary.id),
                                  context: .playlist(id: summary.id, name: String(localized: "我喜欢的音乐")))
    }

    /// 「每日推荐」：the platform's daily list, queued as one.
    public static func playDailySongs() async throws {
        guard AccountStore.shared.isLoggedIn else { throw BridgeError.notLoggedIn }
        let tracks = try await MusicLibrary.dailyRecommendSongs(afresh: false)
        guard !tracks.isEmpty else { throw BridgeError.emptyList }
        PlayerService.shared.play(tracks: tracks, source: .daily, context: .daily)
    }

    /// 「猜你喜欢」：personal FM keeps fetching songs that fit what was played.
    public static func playRadio() async throws {
        guard AccountStore.shared.isLoggedIn else { throw BridgeError.notLoggedIn }
        PlayerService.shared.startFM()
    }
}