import SwiftUI

@main
struct InvoiceManagerApp: App {
    @StateObject private var store = InvoiceStore.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 900, minHeight: 600)
        }
        .windowStyle(.titleBar)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("导入发票...") {
                    NotificationCenter.default.post(name: .importInvoices, object: nil)
                }
                .keyboardShortcut("o", modifiers: .command)
            }
            CommandMenu("导出") {
                Button("导出当前筛选为 Excel") {
                    NotificationCenter.default.post(name: .exportCurrent, object: nil)
                }
                .keyboardShortcut("e", modifiers: .command)
                Button("导出汇总 Excel") {
                    NotificationCenter.default.post(name: .exportSummary, object: nil)
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])
            }
        }
    }
}

extension Notification.Name {
    static let importInvoices = Notification.Name("importInvoices")
    static let exportCurrent = Notification.Name("exportCurrent")
    static let exportSummary = Notification.Name("exportSummary")
}
