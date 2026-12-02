import SwiftUI
import UIKit

final class LjruiAppDelegate: NSObject, UIApplicationDelegate {
    func applicationWillTerminate(_ application: UIApplication) {
        Task { @MainActor in
            ReSAEngineController.shared.requestStop()
        }
    }
}

@main
struct LjruiOMPApp: App {
    @UIApplicationDelegateAdaptor(LjruiAppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            LauncherView()
        }
    }
}
