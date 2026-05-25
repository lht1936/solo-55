import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var store = InvoiceStore.shared
    @State private var selectedProject: String? = nil
    @State private var selectedMonth: String? = nil
    @State private var selectedInvoice: Invoice? = nil
    @State private var isImporting = false
    @State private var importProgress: Double = 0
    @State private var importStatus: String = ""
    @State private var showAlert = false
    @State private var alertMessage = ""
    @State private var showFileImporter = false
    @State private var showProjectEditor = false
    @State private var editingProject: String = ""
    @State private var searchText = ""

    var body: some View {
        NavigationSplitView {
            SidebarView(
                selectedProject: $selectedProject,
                selectedMonth: $selectedMonth,
                projects: store.allProjects(),
                months: store.allMonths(),
                totalCount: store.allInvoices().count,
                projectCounts: Dictionary(uniqueKeysWithValues:
                    store.allProjects().map { ($0, store.invoices(for: $0).count) }
                ),
                grandTotal: store.totalAmount(),
                onImport: {
                    showFileImporter = true
                },
                onExport: {
                    exportCurrent()
                },
                onExportSummary: {
                    exportSummary()
                }
            )
            .navigationSplitViewColumnWidth(min: 220, ideal: 260)
        } content: {
            InvoiceListView(
                invoices: filteredInvoices,
                selectedInvoice: $selectedInvoice,
                searchText: $searchText,
                onDelete: { invoice in
                    store.delete(invoice)
                    if selectedInvoice?.id == invoice.id {
                        selectedInvoice = nil
                    }
                },
                onEditProject: { invoice in
                    editingProject = invoice.project
                    showProjectEditor = true
                }
            )
            .navigationTitle(navigationTitle)
            .navigationSplitViewColumnWidth(min: 350, ideal: 420)
        } detail: {
            if let invoice = selectedInvoice {
                InvoiceDetailView(invoice: invoice)
            } else {
                EmptyDetailView()
            }
        }
        .onAppear {
            setupNotifications()
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.pdf, .png, .jpeg, .tiff, .bmp, .heic],
            allowsMultipleSelection: true
        ) { result in
            handleImportResult(result)
        }
        .alert("提示", isPresented: $showAlert) {
            Button("确定", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
        .alert("修改项目名称", isPresented: $showProjectEditor) {
            TextField("项目名称", text: $editingProject)
            Button("取消", role: .cancel) { }
            Button("保存") {
                if let inv = selectedInvoice {
                    store.updateProject(for: inv, project: editingProject)
                }
            }
        } message: {
            Text("请输入新的项目名称")
        }
        .overlay {
            if isImporting {
                ImportProgressOverlay(progress: importProgress, status: importStatus)
            }
        }
    }

    private var filteredInvoices: [Invoice] {
        store.allInvoices().filter { inv in
            if let project = selectedProject, inv.project != project { return false }
            if let month = selectedMonth, inv.monthYearKey != month { return false }
            if !searchText.isEmpty {
                let search = searchText.lowercased()
                if !inv.title.lowercased().contains(search)
                    && !inv.taxNumber.lowercased().contains(search)
                    && !inv.project.lowercased().contains(search)
                    && !inv.sourceFileName.lowercased().contains(search) {
                    return false
                }
            }
            return true
        }.sorted { $0.date > $1.date }
    }

    private var navigationTitle: String {
        var parts: [String] = []
        if let project = selectedProject {
            parts.append(project)
        }
        if let month = selectedMonth {
            parts.append(month)
        }
        if parts.isEmpty {
            return "全部发票 (\(store.allInvoices().count))"
        }
        return parts.joined(separator: " · ") + " (\(filteredInvoices.count))"
    }

    private func setupNotifications() {
        NotificationCenter.default.addObserver(
            forName: .importInvoices,
            object: nil,
            queue: .main
        ) { _ in
            showFileImporter = true
        }
        NotificationCenter.default.addObserver(
            forName: .exportCurrent,
            object: nil,
            queue: .main
        ) { _ in
            exportCurrent()
        }
        NotificationCenter.default.addObserver(
            forName: .exportSummary,
            object: nil,
            queue: .main
        ) { _ in
            exportSummary()
        }
    }

    private func handleImportResult(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            Task {
                await processFiles(urls)
            }
        case .failure(let error):
            alertMessage = "导入失败：\(error.localizedDescription)"
            showAlert = true
        }
    }

    @MainActor
    private func processFiles(_ urls: [URL]) async {
        isImporting = true
        importProgress = 0
        importStatus = "正在处理..."

        var results: [Invoice] = []
        let total = urls.count

        for (index, url) in urls.enumerated() {
            importStatus = "正在识别：\(url.lastPathComponent)"
            if let result = await OCRService.shared.processFile(at: url) {
                let invoice = Invoice(
                    title: result.title,
                    amount: result.amount,
                    taxNumber: result.taxNumber,
                    date: result.date,
                    project: "未分类",
                    sourceFileName: result.sourceFileName,
                    sourceFileHash: result.sourceFileHash,
                    ocrConfidence: result.confidence,
                    rawText: result.rawText
                )
                results.append(invoice)
            }
            importProgress = Double(index + 1) / Double(total)
        }

        let added = store.addBatch(results)
        isImporting = false
        importProgress = 0

        if added > 0 {
            alertMessage = "成功导入 \(added) 张发票（\(results.count - added) 张重复已跳过）"
        } else {
            alertMessage = results.isEmpty
                ? "未能识别任何发票信息"
                : "所有发票均为重复，已跳过"
        }
        showAlert = true
    }

    private func exportCurrent() {
        let invoices = filteredInvoices
        guard !invoices.isEmpty else {
            alertMessage = "当前筛选下没有发票可导出"
            showAlert = true
            return
        }
        if let url = ExportService.shared.exportToExcel(
            invoices: invoices,
            project: selectedProject,
            month: selectedMonth
        ) {
            NSWorkspace.shared.activateFileViewerSelecting([url])
            alertMessage = "已导出到：\(url.lastPathComponent)"
            showAlert = true
        } else {
            alertMessage = "导出失败"
            showAlert = true
        }
    }

    private func exportSummary() {
        if let url = ExportService.shared.exportSummaryExcel(project: selectedProject) {
            NSWorkspace.shared.activateFileViewerSelecting([url])
            alertMessage = "汇总已导出到：\(url.lastPathComponent)"
            showAlert = true
        } else {
            alertMessage = "导出失败"
            showAlert = true
        }
    }
}
