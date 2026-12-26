import SwiftUI
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        MainActor.assumeIsolated { AppModel.shared.launch() }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        MainActor.assumeIsolated {
            guard !AppModel.shared.active.isEmpty else { return .terminateNow }
            // Az ablak bezárása is ide vezet. Már a kérdés előtt visszahozzuk: ha marad az app, maradjon az ablaka is,
            // és ha a kérdés lenne az utolsó ablak, az eltűnésekor a rendszer újra kérdezne.
            // (A canBecomeMain bezárt ablaknál hamis, ezért nem azzal keressük.)
            if let window = sender.windows.first(where: { !($0 is NSPanel) && $0.styleMask.contains(.titled) }),
               !window.isVisible, !window.isMiniaturized {
                window.makeKeyAndOrderFront(nil)
            }
            let alert = NSAlert()
            alert.messageText = tr("Folyamatban van egy letöltés")
            alert.informativeText = tr("Ha most kilépsz, a sor megmarad, és a következő indításkor onnan folytathatod, ahol abbamaradt.")
            alert.addButton(withTitle: tr("Kilépés"))
            alert.addButton(withTitle: tr("Mégse"))
            return alert.runModal() == .alertFirstButtonReturn ? .terminateNow : .terminateCancel
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        MainActor.assumeIsolated { AppModel.shared.shutdown() }
    }
}

struct DownloaderApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var model = AppModel.shared

    var body: some Scene {
        Window(tr("YouTube Letöltő"), id: "main") {
            ContentView().environmentObject(model)
        }
        .defaultSize(width: 980, height: 700)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button(tr("Letöltési mappa kiválasztása…")) { model.chooseFolder() }.keyboardShortcut("o")
                Button(tr("Letöltési mappa megnyitása")) { model.openFolder() }.keyboardShortcut("o", modifiers: [.command, .shift])
                Divider()
                Button(model.pause == nil ? tr("Szünet") : tr("Folytatás")) { model.togglePause() }
                    .keyboardShortcut(".", modifiers: .command).disabled(!model.flags.hasQueued)
                Button(tr("Hibás letöltések újra")) { model.retryFailed() }.disabled(!model.flags.hasFailed)
                Button(tr("Kész elemek törlése a listáról")) { model.clearFinished() }.disabled(!model.flags.canClear)
            }
        }
    }
}
