import SwiftUI
import Combine

@main
struct CuePilotApp: App {
    @StateObject private var client = CuePilotClient()
    var body: some Scene {
        WindowGroup { ContentView().environmentObject(client) }
    }
}
