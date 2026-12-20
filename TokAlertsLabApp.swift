import SwiftUI

@main
struct TokAlertsLabApp: App {
    @StateObject private var library = MusicLibrary()
    var body: some Scene {
        WindowGroup { ContentView().environmentObject(library).preferredColorScheme(.dark) }
    }
}
