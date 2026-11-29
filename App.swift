import SwiftUI

@main
struct ApiChatIOSApp: App {
    @StateObject private var store = AppStore()
    
    var body: some Scene {
        WindowGroup {
            ChatView()
                .environmentObject(store)
                .preferredColorScheme(.dark) // 强制深色模式，好看！
        }
    }
}
