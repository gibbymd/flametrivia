import AVFoundation
import Combine
import Foundation

/// One recording and the question written for it. The clips are short public-domain and
/// Creative Commons excerpts from Wikimedia Commons, listed in Audio/clips.json.
struct AudioClip: Decodable, Identifiable {
    let id: String
    let groups: [String]
    let category: String
    let question: String
    let choices: [String]
    let explanation: String
    let title: String
    let by: String
    let license: String
    let source: String

    /// The correct choice is always first in clips.json; shuffling happens here.
    func makeQuestion() -> Question {
        var q = Question(text: question, choices: choices, answer: 0, explanation: explanation,
                         symbol: "♪", category: category)
        q.clipID = id
        return q.shuffled()
    }
}

/// The bundled clips, and which subjects they suit. Same rules as the website.
enum ClipLibrary {
    private struct File: Decodable {
        let groups: [String: String]
        let skip: String
        let clips: [AudioClip]
    }

    private static let file: File? = {
        guard let url = Bundle.module.url(forResource: "clips", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(File.self, from: data)
    }()

    static func clip(_ id: String?) -> AudioClip? {
        guard let id else { return nil }
        return file?.clips.first { $0.id == id }
    }

    static func url(for clip: AudioClip) -> URL? {
        Bundle.module.url(forResource: clip.id, withExtension: "m4a")
    }

    static func clips(for subject: String) -> [AudioClip] {
        guard let file else { return [] }
        let allowed = Set("abcdefghijklmnopqrstuvwxyz0123456789")
        let cleaned = String(subject.lowercased().map { allowed.contains($0) ? $0 : " " })
        let s = cleaned.split(separator: " ").joined(separator: " ")
        guard !s.isEmpty, !matches(file.skip, s) else { return [] }
        let groups = Set(file.groups.filter { matches($0.value, s) }.keys)
        return file.clips.filter { !groups.isDisjoint(with: $0.groups) }
    }

    private static func matches(_ pattern: String, _ text: String) -> Bool {
        text.range(of: pattern, options: .regularExpression) != nil
    }

    /// About a third of a round.
    static func share(of count: Int) -> Int { Int((Double(count) / 3).rounded()) }

    /// Clip questions for a round: ones not heard before first, mixed across categories.
    static func pick(subject: String, count: Int, seen: [String]) -> [Question] {
        let heard = Set(seen)
        var fresh: [String: [AudioClip]] = [:]
        var old: [AudioClip] = []
        for clip in clips(for: subject).shuffled() {
            if heard.contains("\(clip.question.prefix(140)) → \((clip.choices.first ?? "").prefix(60))") {
                old.append(clip)
            } else {
                fresh[clip.category, default: []].append(clip)
            }
        }
        var ordered: [AudioClip] = []
        while fresh.values.contains(where: { !$0.isEmpty }) {
            for key in fresh.keys.shuffled() {
                if let next = fresh[key]?.popLast() { ordered.append(next) }
            }
        }
        return (ordered + old).prefix(share(of: count)).map { $0.makeQuestion() }
    }

    /// Positions spread through the round, never first, so the round can start on a text question.
    static func slots(count: Int, clips: Int) -> [Int] {
        guard clips > 0 else { return [] }
        return (0..<clips).map { k in
            let middle = (Double(k) + 0.5) * Double(count) / Double(clips)
            return max(1, min(count - 1, Int(middle.rounded())))
        }
    }
}

/// Plays one clip at a time.
@MainActor
final class ClipPlayer: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published private(set) var playingID: String?
    @Published private(set) var failedID: String?
    @Published private(set) var playedIDs: Set<String> = []
    private var player: AVAudioPlayer?

    func toggle(_ clip: AudioClip) {
        if playingID == clip.id { stop(); return }
        stop()
        failedID = nil
        do {
            guard let url = ClipLibrary.url(for: clip) else { throw CocoaError(.fileNoSuchFile) }
            // .playback: clips are heard even when the ring/silent switch is on silent
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            let p = try AVAudioPlayer(contentsOf: url)
            p.delegate = self
            guard p.play() else { throw CocoaError(.fileReadUnknown) }
            player = p
            playingID = clip.id
            playedIDs.insert(clip.id)
        } catch {
            failedID = clip.id
        }
    }

    func stop() {
        guard player != nil else { return }
        player?.stop()
        player = nil
        playingID = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let finished = ObjectIdentifier(player)
        Task { @MainActor in
            if let current = self.player, ObjectIdentifier(current) == finished { self.stop() }
        }
    }
}
