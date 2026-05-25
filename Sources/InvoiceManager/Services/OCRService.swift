import Foundation
import Vision
import AppKit
import PDFKit

struct OCRResult {
    let title: String
    let amount: Double
    let taxNumber: String
    let date: Date
    let confidence: Double
    let rawText: String
    let sourceFileName: String
    let sourceFileHash: String
}

final class OCRService {
    static let shared = OCRService()

    func processFile(at url: URL) async -> OCRResult? {
        let fileHash = computeFileHash(at: url)
        let fileName = url.lastPathComponent
        let ext = url.pathExtension.lowercased()

        if ext == "pdf" {
            return await processPDF(at: url, fileName: fileName, fileHash: fileHash)
        } else if ["png", "jpg", "jpeg", "tiff", "tif", "bmp", "heic"].contains(ext) {
            return await processImage(at: url, fileName: fileName, fileHash: fileHash)
        }
        return nil
    }

    private func processPDF(at url: URL, fileName: String, fileHash: String) async -> OCRResult? {
        guard let document = PDFDocument(url: url),
              let page = document.page(at: 0),
              let pageImage = page.thumbnail(of: NSSize(width: 1240, height: 1754), for: .mediaBox),
              let cgImage = pageImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return nil
        }
        return await recognize(cgImage: cgImage, fileName: fileName, fileHash: fileHash)
    }

    private func processImage(at url: URL, fileName: String, fileHash: String) async -> OCRResult? {
        guard let image = NSImage(contentsOf: url),
              let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let cgImage = bitmap.cgImage else {
            return nil
        }
        return await recognize(cgImage: cgImage, fileName: fileName, fileHash: fileHash)
    }

    private func recognize(cgImage: CGImage, fileName: String, fileHash: String) async -> OCRResult? {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = ["zh-Hans", "en-US"]

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return nil
        }

        guard let observations = request.results else { return nil }

        let textObservations = observations.compactMap { $0.topCandidates(1).first?.string }
        let fullText = textObservations.joined(separator: "\n")
        let totalConfidence = observations.compactMap { Double($0.topCandidates(1).first?.confidence ?? 0) }.reduce(0, +)
        let avgConfidence = observations.isEmpty ? 0.0 : totalConfidence / Double(observations.count)

        let parsed = parseInvoiceText(fullText)
        return OCRResult(
            title: parsed.title,
            amount: parsed.amount,
            taxNumber: parsed.taxNumber,
            date: parsed.date,
            confidence: avgConfidence,
            rawText: fullText,
            sourceFileName: fileName,
            sourceFileHash: fileHash
        )
    }

    private func parseInvoiceText(_ text: String) -> (title: String, amount: Double, taxNumber: String, date: Date) {
        var title = ""
        var amount: Double = 0.0
        var taxNumber = ""
        var date = Date()

        let lines = text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }

        for (index, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { continue }

            if title.isEmpty {
                let titlePatterns = [
                    #"购\s*买\s*方[\s：:]*([^\n]+)"#,
                    #"名\s*称[\s：:]*([^\n]+)"#,
                    #"抬\s*头[\s：:]*([^\n]+)"#,
                    #"^(.{2,30}公司.*)$"#,
                    #"^(.{2,30}有限公司.*)$"#,
                    #"^(.{2,30}研究院.*)$"#,
                    #"^(.{2,30}学院.*)$"#,
                    #"^(.{2,30}大学.*)$"#
                ]
                for pattern in titlePatterns {
                    if let match = trimmed.range(of: pattern, options: .regularExpression) {
                        let matched = String(trimmed[match])
                        let cleaned = matched.replacingOccurrences(of: #"^购\s*买\s*方[\s：:]*"#, with: "", options: .regularExpression)
                            .replacingOccurrences(of: #"^名\s*称[\s：:]*"#, with: "", options: .regularExpression)
                            .replacingOccurrences(of: #"^抬\s*头[\s：:]*"#, with: "", options: .regularExpression)
                        if !cleaned.isEmpty {
                            title = cleaned
                            break
                        }
                    }
                }
            }

            if amount == 0.0 {
                let amountPatterns = [
                    #"[¥￥]\s*([0-9]+(?:\.[0-9]+)?)"#,
                    #"金\s*额[\s（(]合\s*计[）)\s]*[：:]?\s*[¥￥]?\s*([0-9]+(?:\.[0-9]+)?)"#,
                    #"价\s*税\s*合\s*计[\s（(]小\s*写[）)\s]*[：:]?\s*[¥￥]?\s*([0-9]+(?:\.[0-9]+)?)"#,
                    #"合\s*计[\s：:]*\s*[¥￥]?\s*([0-9]+(?:\.[0-9]+)?)"#,
                    #"小\s*写[\s：:]*\s*[¥￥]?\s*([0-9]+(?:\.[0-9]+)?)"#,
                    #"总\s*额[\s：:]*\s*[¥￥]?\s*([0-9]+(?:\.[0-9]+)?)"#,
                    #"应\s*付[\s：:]*\s*[¥￥]?\s*([0-9]+(?:\.[0-9]+)?)"#
                ]
                for pattern in amountPatterns {
                    if let match = trimmed.range(of: pattern, options: .regularExpression) {
                        let matched = String(trimmed[match])
                        let numStr = matched.replacingOccurrences(of: #"[^0-9.]"#, with: "", options: .regularExpression)
                        if let val = Double(numStr), val > 0 {
                            amount = val
                            break
                        }
                    }
                }
            }

            if taxNumber.isEmpty {
                let taxPatterns = [
                    #"纳\s*税\s*人\s*识\s*别\s*号[\s：:]*\s*([0-9A-Za-z]{15,20})"#,
                    #"税\s*号[\s：:]*\s*([0-9A-Za-z]{15,20})"#,
                    #"统\s*一\s*社\s*会\s*信\s*用\s*代\s*码[\s：:]*\s*([0-9A-Za-z]{15,20})"#,
                    #"([0-9]{15,20})"#
                ]
                for pattern in taxPatterns {
                    if let match = trimmed.range(of: pattern, options: .regularExpression) {
                        let matched = String(trimmed[match])
                        let cleaned = matched.replacingOccurrences(of: #"^[^0-9A-Za-z]*"#, with: "", options: .regularExpression)
                        if cleaned.count >= 15 && cleaned.count <= 20 {
                            taxNumber = cleaned
                            break
                        }
                    }
                }
            }

            if date == Date() && index < 3 {
                let datePatterns = [
                    #"(\d{4})\s*[年\-/.]\s*(\d{1,2})\s*[月\-/.]\s*(\d{1,2})"#,
                    #"(\d{4})[\-/.](\d{1,2})[\-/.](\d{1,2})"#,
                    #"(\d{4})(\d{2})(\d{2})"#
                ]
                for pattern in datePatterns {
                    if let match = trimmed.range(of: pattern, options: .regularExpression) {
                        let matched = String(trimmed[match])
                        let digits = matched.replacingOccurrences(of: #"[^0-9]"#, with: "", options: .regularExpression)
                        if digits.count >= 8 {
                            let yearStr = String(digits.prefix(4))
                            let monthStr = String(digits.dropFirst(4).prefix(2))
                            let dayStr = String(digits.dropFirst(6).prefix(2))
                            if let y = Int(yearStr), let m = Int(monthStr), let d = Int(dayStr),
                               let comps = DateComponents(calendar: .current, year: y, month: m, day: d).date {
                                date = comps
                                break
                            }
                        }
                    }
                }
            }
        }

        if title.isEmpty {
            for line in lines where line.count >= 2 && line.count <= 40 {
                if line.contains("公司") || line.contains("有限") || line.contains("研究") || line.contains("学院") || line.contains("大学") {
                    title = line
                    break
                }
            }
        }

        if title.isEmpty {
            title = "未识别"
        }

        return (title, amount, taxNumber, date)
    }

    private func computeFileHash(at url: URL) -> String {
        guard let data = try? Data(contentsOf: url) else { return "" }
        return data.hashValue.description
    }
}
