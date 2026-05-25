import SwiftUI

struct InvoiceDetailView: View {
    let invoice: Invoice

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy年MM月dd日"
        return f
    }()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                headerSection
                infoSection
                ocrSection
            }
            .padding(24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("¥\(String(format: "%.2f", invoice.amount))")
                .font(.system(size: 36, weight: .bold))
                .foregroundColor(.accentColor)

            Text(invoice.title)
                .font(.title2)
                .fontWeight(.semibold)

            HStack(spacing: 8) {
                Text(invoice.project)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.accentColor.opacity(0.1))
                    .cornerRadius(4)

                Text(invoice.monthYearKey)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.secondary.opacity(0.1))
                    .cornerRadius(4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var infoSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("发票信息")
                .font(.headline)
                .foregroundColor(.secondary)

            VStack(spacing: 0) {
                infoRow(label: "抬头", value: invoice.title)
                infoRow(label: "项目", value: invoice.project)
                infoRow(label: "税号", value: invoice.taxNumber.isEmpty ? "未识别" : invoice.taxNumber)
                infoRow(label: "日期", value: dateFormatter.string(from: invoice.date))
                infoRow(label: "金额", value: "¥\(String(format: "%.2f", invoice.amount))")
                infoRow(label: "文件名", value: invoice.sourceFileName)
            }
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
        }
    }

    private func infoRow(label: String, value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .frame(width: 60, alignment: .leading)
            Text(value)
                .font(.subheadline)
                .textSelection(.enabled)
            Spacer()
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.secondary.opacity(0.1))
                .frame(height: 0.5)
        }
    }

    private var ocrSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("OCR 识别原文")
                    .font(.headline)
                    .foregroundColor(.secondary)
                Spacer()
                Text(String(format: "置信度 %.0f%%", invoice.ocrConfidence * 100))
                    .font(.caption)
                    .foregroundColor(invoice.ocrConfidence > 0.8 ? .green : .orange)
            }

            ScrollView {
                Text(invoice.rawText)
                    .font(.system(.body, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: 300)
            .padding(12)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
        }
    }
}

struct EmptyDetailView: View {
    var body: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "doc.text")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("选择一张发票查看详情")
                .font(.title3)
                .foregroundColor(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ImportProgressOverlay: View {
    let progress: Double
    let status: String

    var body: some View {
        ZStack {
            Color.black.opacity(0.3)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                ProgressView(value: progress)
                    .progressViewStyle(.linear)
                    .frame(width: 240)

                Text(status)
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Text(String(format: "%.0f%%", progress * 100))
                    .font(.headline)
            }
            .padding(24)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(NSColor.windowBackgroundColor))
            )
            .shadow(color: .black.opacity(0.2), radius: 20)
        }
    }
}
