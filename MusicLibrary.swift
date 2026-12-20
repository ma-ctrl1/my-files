import Foundation
import Combine
import AVFoundation
import UniformTypeIdentifiers

struct Track: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var filename: String
    var duration: Double
}

@MainActor final class MusicLibrary: ObservableObject {
    @Published private(set) var tracks: [Track] = []
    @Published var currentTrackID: UUID?
    @Published var isPlaying = false
    @Published var currentTime: Double = 0
    @Published var duration: Double = 0
    @Published var playlists: [String: [UUID]] = ["المفضلة": []]
    private var player: AVAudioPlayer?
    private var progressTimer: Timer?
    private let folder: URL
    private let metadataURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        folder = docs.appendingPathComponent("ImportedAudio", isDirectory: true)
        metadataURL = docs.appendingPathComponent("library.json")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        load()
    }

    func importFiles(_ urls: [URL]) {
        for source in urls {
            let access = source.startAccessingSecurityScopedResource()
            defer { if access { source.stopAccessingSecurityScopedResource() } }
            let destination = folder.appendingPathComponent(UUID().uuidString + "." + source.pathExtension)
            do {
                try FileManager.default.copyItem(at: source, to: destination)
                let audio = try AVAudioPlayer(contentsOf: destination)
                let track = Track(title: source.deletingPathExtension().lastPathComponent,
                                  filename: destination.lastPathComponent, duration: audio.duration)
                tracks.append(track)
            } catch { print("Import failed: \(error)") }
        }
        save()
    }

    func play(_ track: Track) {
        let url = folder.appendingPathComponent(track.filename)
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            player = try AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay(); player?.play()
            currentTrackID = track.id; duration = player?.duration ?? track.duration
            currentTime = 0; isPlaying = true
            progressTimer?.invalidate()
            progressTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    guard let self, let player = self.player else { return }
                    self.currentTime = player.currentTime
                    if !player.isPlaying && player.currentTime >= player.duration { self.isPlaying = false; self.progressTimer?.invalidate() }
                }
            }
        } catch { print("Playback failed: \(error)") }
    }

    func togglePlayback() {
        guard let player else { return }
        if player.isPlaying { player.pause(); isPlaying = false }
        else { player.play(); isPlaying = true }
    }

    func seek(to value: Double) { player?.currentTime = value; currentTime = value }
    func delete(_ track: Track) {
        if currentTrackID == track.id { progressTimer?.invalidate(); player?.stop(); player = nil; currentTrackID = nil; isPlaying = false }
        try? FileManager.default.removeItem(at: folder.appendingPathComponent(track.filename))
        tracks.removeAll { $0.id == track.id }
        playlists = playlists.mapValues { $0.filter { $0 != track.id } }
        save()
    }
    func createPlaylist(_ name: String) { let clean = name.trimmingCharacters(in: .whitespacesAndNewlines); if !clean.isEmpty { playlists[clean, default: []] = []; save() } }
    func add(_ track: Track, to playlist: String) { if !(playlists[playlist] ?? []).contains(track.id) { playlists[playlist, default: []].append(track.id); save() } }
    func tracks(in playlist: String) -> [Track] { let ids = playlists[playlist] ?? []; return ids.compactMap { id in tracks.first { $0.id == id } } }

    private func save() {
        let data = try? JSONEncoder().encode(SavedLibrary(tracks: tracks, playlists: playlists))
        try? data?.write(to: metadataURL, options: .atomic)
    }
    private func load() {
        guard let data = try? Data(contentsOf: metadataURL), let saved = try? JSONDecoder().decode(SavedLibrary.self, from: data) else { return }
        tracks = saved.tracks.filter { FileManager.default.fileExists(atPath: folder.appendingPathComponent($0.filename).path) }
        playlists = saved.playlists
    }
}
private struct SavedLibrary: Codable { var tracks: [Track]; var playlists: [String: [UUID]] }
