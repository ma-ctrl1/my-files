import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var library: MusicLibrary
    @State private var showImporter = false
    @State private var showNewPlaylist = false
    @State private var playlistName = ""
    @State private var selectedPlaylist: String?
    @State private var showPlaylistPicker: Track?

    private let accent = Color(red: 0.91, green: 0.24, blue: 0.72)
    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(colors: [Color(red: 0.12, green: 0.08, blue: 0.25), .black], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 22) {
                        header
                        HStack(spacing: 12) {
                            statCard("الأغاني", value: "\(library.tracks.count)", icon: "music.note.list")
                            statCard("القوائم", value: "\(library.playlists.count)", icon: "text.badge.plus")
                        }
                        playlistsSection
                        tracksSection
                    }.padding(18)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .bottom) { miniPlayer }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.audio, .mp3, .mpeg4Audio, .wav, .aiff], allowsMultipleSelection: true) { result in
                if case .success(let urls) = result { library.importFiles(urls) }
            }
            .alert("قائمة تشغيل جديدة", isPresented: $showNewPlaylist) {
                TextField("اسم القائمة", text: $playlistName)
                Button("إنشاء") { library.createPlaylist(playlistName); playlistName = "" }
                Button("إلغاء", role: .cancel) { playlistName = "" }
            }
            .confirmationDialog("إضافة إلى قائمة", isPresented: Binding(get: { showPlaylistPicker != nil }, set: { if !$0 { showPlaylistPicker = nil } }), titleVisibility: .visible) {
                ForEach(Array(library.playlists.keys).sorted(), id: \.self) { name in
                    Button(name) { if let track = showPlaylistPicker { library.add(track, to: name) }; showPlaylistPicker = nil }
                }
            }
        }
        .tint(accent)
    }

    private var header: some View {
        VStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 30).fill(LinearGradient(colors: [accent, Color.purple, Color.blue.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)).frame(width: 104, height: 104).shadow(color: accent.opacity(0.35), radius: 24)
                Image(systemName: "waveform").font(.system(size: 46, weight: .medium)).foregroundStyle(.white)
            }
            Text("TokAlerts Lab").font(.system(size: 30, weight: .bold, design: .rounded))
            Text("مشغّل موسيقى مستقل • مكتبة بلا حدود").font(.subheadline).foregroundStyle(.white.opacity(0.65))
            Button { showImporter = true } label: {
                Label("استيراد ملفات الموسيقى", systemImage: "plus.circle.fill").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 15).background(LinearGradient(colors: [accent, .purple], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 16))
            }.buttonStyle(.plain)
        }.padding(.top, 28)
    }

    private func statCard(_ title: String, value: String, icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.title2).foregroundStyle(accent)
            VStack(alignment: .leading, spacing: 3) { Text(value).font(.title2.bold()).contentTransition(.numericText()); Text(title).font(.caption).foregroundStyle(.white.opacity(0.6)) }
            Spacer(minLength: 0)
        }.padding(16).frame(maxWidth: .infinity).background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 18))
    }

    private var playlistsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack { Text("قوائم التشغيل").font(.title3.bold()); Spacer(); Button { showNewPlaylist = true } label: { Label("جديدة", systemImage: "plus") }.font(.subheadline) }
            if library.playlists.isEmpty { emptyHint("أنشئ أول قائمة تشغيل") }
            else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Array(library.playlists.keys).sorted(), id: \.self) { name in
                            Button { selectedPlaylist = selectedPlaylist == name ? nil : name } label: {
                                VStack(alignment: .leading, spacing: 8) { Image(systemName: "music.note.list").font(.title2); Text(name).font(.subheadline.bold()); Text("\(library.tracks(in: name).count) أغنية").font(.caption).opacity(0.65) }
                                    .foregroundStyle(.white).padding(14).frame(width: 140, alignment: .leading).background(selectedPlaylist == name ? accent.opacity(0.35) : .white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16)).overlay(RoundedRectangle(cornerRadius: 16).stroke(selectedPlaylist == name ? accent : .clear, lineWidth: 1))
                            }.buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var tracksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack { Text(selectedPlaylist ?? "كل الأغاني").font(.title3.bold()); Spacer(); Text("\(visibleTracks.count) عنصر").font(.caption).foregroundStyle(.white.opacity(0.55)) }
            if visibleTracks.isEmpty { emptyHint("استورد ملفات صوتية من جهازك للبدء") }
            ForEach(visibleTracks) { track in
                HStack(spacing: 12) {
                    Button { library.play(track) } label: {
                        RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.09)).frame(width: 48, height: 48).overlay(Image(systemName: library.currentTrackID == track.id && library.isPlaying ? "waveform" : "music.note").foregroundStyle(accent))
                    }.buttonStyle(.plain)
                    Button { library.play(track) } label: {
                        VStack(alignment: .leading, spacing: 4) { Text(track.title).font(.subheadline.weight(.semibold)).lineLimit(1); Text(time(track.duration)).font(.caption).foregroundStyle(.white.opacity(0.55)) }
                    }.buttonStyle(.plain)
                    Spacer()
                    Button { showPlaylistPicker = track } label: { Image(systemName: "text.badge.plus").foregroundStyle(.white.opacity(0.75)).padding(8) }
                    Button(role: .destructive) { library.delete(track) } label: { Image(systemName: "trash").foregroundStyle(.red.opacity(0.8)).padding(8) }
                }.padding(10).background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 15))
            }
        }
    }

    private var visibleTracks: [Track] { selectedPlaylist.map { library.tracks(in: $0) } ?? library.tracks }
    private var miniPlayer: some View {
        Group {
            if let id = library.currentTrackID, let track = library.tracks.first(where: { $0.id == id }) {
                VStack(spacing: 8) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) { Text(track.title).font(.subheadline.bold()).lineLimit(1); Text("يعمل الآن").font(.caption2).foregroundStyle(.white.opacity(0.55)) }
                        Spacer()
                        Button { library.togglePlayback() } label: { Image(systemName: library.isPlaying ? "pause.fill" : "play.fill").font(.title2).frame(width: 42, height: 42).background(accent, in: Circle()) }
                    }
                    Slider(value: Binding(get: { library.currentTime }, set: { library.seek(to: $0) }), in: 0...max(library.duration, 1))
                }.padding(.horizontal, 18).padding(.top, 12).padding(.bottom, 8).background(.ultraThinMaterial)
            }
        }
    }
    private func emptyHint(_ text: String) -> some View { Text(text).font(.subheadline).foregroundStyle(.white.opacity(0.5)).frame(maxWidth: .infinity).padding(22).background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 16)) }
    private func time(_ seconds: Double) -> String { guard seconds.isFinite else { return "--:--" }; return String(format: "%d:%02d", Int(seconds) / 60, Int(seconds) % 60) }
}
