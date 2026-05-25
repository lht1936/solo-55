import Foundation
import AppKit

final class ExportService {
    static let shared = ExportService()

    func exportToExcel(invoices: [Invoice], project: String? = nil, month: String? = nil) -> URL? {
        let filtered = invoices.filter { inv in
            if let project = project, inv.project != project { return false }
            if let month = month, inv.monthYearKey != month { return false }
            return true
        }

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"

        var csvLines: [String] = []
        csvLines.append("序号,项目,抬头,税号,日期,金额(元),文件名,识别置信度")

        for (index, inv) in filtered.enumerated() {
            let row = [
                String(index + 1),
                csvSafe(inv.project),
                csvSafe(inv.title),
                csvSafe(inv.taxNumber),
                dateFormatter.string(from: inv.date),
                String(format: "%.2f", inv.amount),
                csvSafe(inv.sourceFileName),
                String(format: "%.1f%%", inv.ocrConfidence * 100)
            ]
            csvLines.append(row.joined(separator: ","))
        }

        let total = filtered.reduce(0.0) { $0 + $1.amount }
        csvLines.append("")
        csvLines.append(",,,,合计,,,\(String(format: "%.2f", total))")

        let csvString = "\u{FEFF}" + csvLines.joined(separator: "\n")

        let tempDir = FileManager.default.temporaryDirectory
        let fileName = "报销单_\(Date().formatted(.dateTime.year().month().day().hour().minute().second()))_.csv"
        let fileURL = tempDir.appendingPathComponent(fileName)

        do {
            try csvString.write(to: fileURL, atomically: true, encoding: .utf8)
            return fileURL
        } catch {
            return nil
        }
    }

    @MainActor
    func exportSummaryExcel(project: String? = nil) -> URL? {
        let store = InvoiceStore.shared
        let allInvoices = store.allInvoices()

        let filtered = allInvoices.filter { inv in
            if let project = project, inv.project != project { return false }
            return true
        }

        let grouped = Dictionary(grouping: filtered) { $0.monthYearKey }

        var csvLines: [String] = []
        csvLines.append("月份,项目,抬头,税号,日期,金额(元),文件名")

        for month in grouped.keys.sorted(by: >) {
            if let invs = grouped[month] {
                for inv in invs {
                    let dateFormatter = DateFormatter()
                    dateFormatter.dateFormat = "yyyy-MM-dd"
                    let row = [
                        month,
                        csvSafe(inv.project),
                        csvSafe(inv.title),
                        csvSafe(inv.taxNumber),
                        dateFormatter.string(from: inv.date),
                        String(format: "%.2f", inv.amount),
                        csvSafe(inv.sourceFileName)
                    ]
                    csvLines.append(row.joined(separator: ","))
                }
                let monthTotal = invs.reduce(0.0) { $0 + $1.amount }
                csvLines.append(",,,\(month) 小计,,\(String(format: "%.2f", monthTotal)),")
            }
        }

        let grandTotal = filtered.reduce(0.0) { $0 + $1.amount }
        csvLines.append("")
        csvLines.append(",,,,总计,,\(String(format: "%.2f", grandTotal))")

        let csvString = "\u{FEFF}" + csvLines.joined(separator: "\n")

        let tempDir = FileManager.default.temporaryDirectory
        let fileName = "报销汇总_\(Date().formatted(.dateTime.year().month().day().hour().minute().second()))_.csv"
        let fileURL = tempDir.appendingPathComponent(fileName)

        do {
            try csvString.write(to: fileURL, atomically: true, encoding: .utf8)
            return fileURL
        } catch {
            return nil
        }
    }

    private func csvSafe(_ str: String) -> String {
        let escaped = str.replacingOccurrences(of: "\"", with: "\"\"")
        if escaped.contains(",") || escaped.contains("\"") || escaped.contains("\n") {
            return "\"\(escaped)\""
        }
        return escaped
    }
}
