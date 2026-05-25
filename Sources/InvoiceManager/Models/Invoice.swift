import Foundation

final class Invoice: Identifiable {
    var id: UUID = UUID()
    var title: String = ""
    var amount: Double = 0.0
    var taxNumber: String = ""
    var date: Date = Date()
    var project: String = ""
    var sourceFileName: String = ""
    var sourceFileHash: String = ""
    var ocrConfidence: Double = 0.0
    var rawText: String = ""
    var createdAt: Date = Date()

    init(
        title: String,
        amount: Double,
        taxNumber: String,
        date: Date,
        project: String,
        sourceFileName: String,
        sourceFileHash: String,
        ocrConfidence: Double,
        rawText: String
    ) {
        self.title = title
        self.amount = amount
        self.taxNumber = taxNumber
        self.date = date
        self.project = project
        self.sourceFileName = sourceFileName
        self.sourceFileHash = sourceFileHash
        self.ocrConfidence = ocrConfidence
        self.rawText = rawText
    }

    var deduplicationKey: String {
        let roundedAmount = String(format: "%.2f", amount)
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyyMMdd"
        let dateStr = dateFormatter.string(from: date)
        return "\(roundedAmount)_\(dateStr)_\(String(title.suffix(4)))_\(taxNumber)"
    }

    var monthYearKey: String {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month], from: date)
        return String(format: "%04d-%02d", components.year ?? 0, components.month ?? 0)
    }
}
