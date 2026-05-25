import Foundation
import Combine

@MainActor
final class InvoiceStore: ObservableObject {
    static let shared = InvoiceStore()

    @Published private(set) var invoices: [Invoice] = []
    private let persistencePath: URL

    init() {
        let fileManager = FileManager.default
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appDir = appSupport.appendingPathComponent("InvoiceManager")
        try? fileManager.createDirectory(at: appDir, withIntermediateDirectories: true)
        self.persistencePath = appDir.appendingPathComponent("invoices.json")
        load()
    }

    func load() {
        guard let data = try? Data(contentsOf: persistencePath),
              let decoded = try? JSONDecoder().decode([InvoiceDTO].self, from: data) else {
            invoices = []
            return
        }
        invoices = decoded.map { $0.toInvoice() }
    }

    func save() {
        let dtos = invoices.map { InvoiceDTO(from: $0) }
        if let data = try? JSONEncoder().encode(dtos) {
            try? data.write(to: persistencePath, options: .atomic)
        }
    }

    func allInvoices() -> [Invoice] {
        invoices
    }

    func invoices(for project: String) -> [Invoice] {
        invoices.filter { $0.project == project }
    }

    func allProjects() -> [String] {
        Array(Set(invoices.map { $0.project })).sorted()
    }

    func allMonths() -> [String] {
        Array(Set(invoices.map { $0.monthYearKey })).sorted(by: >)
    }

    func isDuplicate(_ invoice: Invoice) -> Bool {
        invoices.contains { existing in
            existing.deduplicationKey == invoice.deduplicationKey
                || existing.sourceFileHash == invoice.sourceFileHash
        }
    }

    func add(_ invoice: Invoice) {
        if !isDuplicate(invoice) {
            invoices.append(invoice)
            save()
        }
    }

    func addBatch(_ newInvoices: [Invoice]) -> Int {
        var added = 0
        for inv in newInvoices {
            if !isDuplicate(inv) {
                invoices.append(inv)
                added += 1
            }
        }
        if added > 0 {
            save()
        }
        return added
    }

    func delete(_ invoice: Invoice) {
        invoices.removeAll { $0.id == invoice.id }
        save()
    }

    func updateProject(for invoice: Invoice, project: String) {
        invoice.project = project
        save()
    }

    func totalAmount(for project: String? = nil, month: String? = nil) -> Double {
        invoices.filter { inv in
            if let project = project, inv.project != project { return false }
            if let month = month, inv.monthYearKey != month { return false }
            return true
        }.reduce(0) { $0 + $1.amount }
    }

    func clearAll() {
        invoices.removeAll()
        save()
    }
}

struct InvoiceDTO: Codable {
    var id: UUID
    var title: String
    var amount: Double
    var taxNumber: String
    var date: Date
    var project: String
    var sourceFileName: String
    var sourceFileHash: String
    var ocrConfidence: String
    var rawText: String
    var createdAt: Date

    init(from invoice: Invoice) {
        self.id = invoice.id
        self.title = invoice.title
        self.amount = invoice.amount
        self.taxNumber = invoice.taxNumber
        self.date = invoice.date
        self.project = invoice.project
        self.sourceFileName = invoice.sourceFileName
        self.sourceFileHash = invoice.sourceFileHash
        self.ocrConfidence = String(invoice.ocrConfidence)
        self.rawText = invoice.rawText
        self.createdAt = invoice.createdAt
    }

    func toInvoice() -> Invoice {
        Invoice(
            title: title,
            amount: amount,
            taxNumber: taxNumber,
            date: date,
            project: project,
            sourceFileName: sourceFileName,
            sourceFileHash: sourceFileHash,
            ocrConfidence: Double(ocrConfidence) ?? 0.0,
            rawText: rawText
        )
    }
}
