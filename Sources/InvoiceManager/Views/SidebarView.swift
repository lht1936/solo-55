import SwiftUI

struct SidebarView: View {
    @Binding var selectedProject: String?
    @Binding var selectedMonth: String?
    let projects: [String]
    let months: [String]
    let totalCount: Int
    let projectCounts: [String: Int]
    let grandTotal: Double
    var onImport: () -> Void
    var onExport: () -> Void
    var onExportSummary: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            headerSection
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 8)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    allSection
                    projectSection
                    monthSection
                }
                .padding(.horizontal, 12)
                .padding(.top, 12)
            }

            Spacer()

            bottomSection
                .padding(16)
        }
        .background(Color(NSColor.controlBackgroundColor))
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("发票管理")
                .font(.title2)
                .fontWeight(.bold)
            Text("共 \(totalCount) 张 · 总计 ¥\(String(format: "%.2f", grandTotal))")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var allSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("全部")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
                .padding(.bottom, 2)

            Button {
                selectedProject = nil
                selectedMonth = nil
            } label: {
                HStack {
                    Image(systemName: "tray.full")
                        .foregroundColor(isAllSelected ? .accentColor : .secondary)
                    Text("全部发票")
                    Spacer()
                    Text("\(totalCount)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 10)
                .background(isAllSelected ? Color.accentColor.opacity(0.15) : Color.clear)
                .cornerRadius(6)
            }
            .buttonStyle(.plain)
        }
    }

    private var projectSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("按项目")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
                .padding(.bottom, 2)

            ForEach(projects, id: \.self) { project in
                Button {
                    selectedProject = project
                    selectedMonth = nil
                } label: {
                    HStack {
                        Image(systemName: "folder")
                            .foregroundColor(isProjectSelected(project) ? .accentColor : .secondary)
                        Text(project)
                            .lineLimit(1)
                        Spacer()
                        Text("\(projectCounts[project] ?? 0)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                    .padding(.horizontal, 10)
                    .background(isProjectSelected(project) ? Color.accentColor.opacity(0.15) : Color.clear)
                    .cornerRadius(6)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var monthSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("按月份")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
                .padding(.bottom, 2)

            ForEach(months, id: \.self) { month in
                Button {
                    selectedMonth = month
                    selectedProject = nil
                } label: {
                    HStack {
                        Image(systemName: "calendar")
                            .foregroundColor(isMonthSelected(month) ? .accentColor : .secondary)
                        Text(month)
                        Spacer()
                    }
                    .padding(.vertical, 4)
                    .padding(.horizontal, 10)
                    .background(isMonthSelected(month) ? Color.accentColor.opacity(0.15) : Color.clear)
                    .cornerRadius(6)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var bottomSection: some View {
        VStack(spacing: 8) {
            Button(action: onImport) {
                Label("导入发票", systemImage: "plus.circle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)

            HStack(spacing: 8) {
                Button(action: onExport) {
                    Label("导出", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.bordered)

                Button(action: onExportSummary) {
                    Label("汇总", systemImage: "tablecells")
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var isAllSelected: Bool {
        selectedProject == nil && selectedMonth == nil
    }

    private func isProjectSelected(_ project: String) -> Bool {
        selectedProject == project
    }

    private func isMonthSelected(_ month: String) -> Bool {
        selectedMonth == month
    }
}
