import SwiftUI

struct InvoiceListView: View {
    let invoices: [Invoice]
    @Binding var selectedInvoice: Invoice?
    @Binding var searchText: String
    var onDelete: (Invoice) -> Void
    var onEditProject: (Invoice) -> Void

    var body: some View {
        VStack(spacing: 0) {
            searchBar

            Divider()

            if invoices.isEmpty {
                emptyState
            } else {
                List(selection: $selectedInvoice) {
                    ForEach(invoices, id: \.id) { invoice in
                        InvoiceRow(invoice: invoice, onEditProject: onEditProject)
                            .tag(invoice)
                            .contextMenu {
                                Button {
                                    onDelete(invoice)
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                                Button {
                                    onEditProject(invoice)
                                } label: {
                                    Label("修改项目", systemImage: "pencil")
                                }
                            }
                    }
                }
                .listStyle(.inset)
            }
        }
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
            TextField("搜索抬头/税号/项目/文件名", text: $searchText)
                .textFieldStyle(.plain)
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .background(Color(NSColor.controlBackgroundColor))
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "doc.text.viewfinder")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            Text("暂无发票")
                .font(.title3)
                .foregroundColor(.secondary)
            Text("点击「导入发票」开始扫描")
                .font(.caption)
                .foregroundColor(.tertiary)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct InvoiceRow: View {
    let invoice: Invoice
    var onEditProject: (Invoice) -> Void

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(invoice.title)
                    .font(.headline)
                    .lineLimit(1)

                Text(invoice.project)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.accentColor.opacity(0.1))
                    .cornerRadius(4)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text("¥\(String(format: "%.2f", invoice.amount))")
                    .font(.headline)
                    .foregroundColor(.accentColor)

                Text(dateFormatter.string(from: invoice.date))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
    }
}
