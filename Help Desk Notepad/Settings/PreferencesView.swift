import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct PreferencesView: View {
    @EnvironmentObject private var settings: AppSettings
    @ObservedObject var toastCenter: ToastCenter

    @State private var isPostingTest = false
    @State private var exportStartDate: Date = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
    @State private var exportEndDate: Date = Date()
    @State private var exportResult: String?

    var body: some View {
        TabView {
            formTab
                .tabItem { Label("General", systemImage: "slider.horizontal.3") }
            schoolsTab
                .tabItem { Label("Schools", systemImage: "building.columns") }
            exportTab
                .tabItem { Label("Export", systemImage: "square.and.arrow.up") }
        }
        .padding(24)
        .frame(width: 600, height: 420)
    }

    private var formTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                GroupBox("Slack Webhook") {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Incoming webhook URL is required for posting.")
                            .font(.callout)
                        TextField("https://hooks.slack.com/services/...", text: $settings.slackWebhookURL)
                            .textFieldStyle(.roundedBorder)
                        HStack {
                            Button {
                                postTestMessage()
                            } label: {
                                if isPostingTest {
                                    ProgressView()
                                } else {
                                    Label("Send Test", systemImage: "paperplane")
                                }
                            }
                            .disabled(isPostingTest)
                        }
                    }
                }

                GroupBox("Logging") {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Tickets are prepended to tickets.csv inside the selected folder.")
                            .font(.callout)
                        HStack {
                            Text(settings.logFolderURL.path())
                                .font(.system(.body, design: .monospaced))
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Spacer()
                            Button("Choose Folder") { chooseLogFolder() }
                        }
                    }
                }

                GroupBox("Behavior") {
                    VStack(alignment: .leading, spacing: 12) {
                        Toggle("Auto-fill blanks with \"N/A\"", isOn: $settings.fillBlanksWithNA)
                        Toggle("Hide empty \"Student\" line", isOn: $settings.hideEmptyStudent)
                        Toggle("Enable wrap in editors", isOn: $settings.wrapEditors)
                        Toggle("Allow Accessibility paste to front app", isOn: $settings.autoPasteEnabled)
                        HStack {
                            Text("Default opacity")
                            Slider(value: $settings.defaultOpacity, in: 0.4...1.0)
                            Text(String(format: "%.0f%%", settings.defaultOpacity * 100))
                                .frame(width: 60, alignment: .trailing)
                        }
                    }
                }

                GroupBox("Appearance") {
                    VStack(alignment: .leading, spacing: 12) {
                        Toggle("Show Dock icon", isOn: $settings.showDockIcon)
                        Toggle("Show menu bar icon", isOn: $settings.showMenuBarIcon)
                    }
                }

                GroupBox("Hotkeys") {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(HotkeyAction.allCases) { action in
                            HStack {
                                Text(action.displayName)
                                Spacer()
                                if let existing = settings.hotkeyBindings[action] {
                                    HotkeyCaptureField(binding: Binding(
                                        get: { settings.hotkeyBindings[action] ?? existing },
                                        set: { settings.hotkeyBindings[action] = $0 }
                                    ))
                                    .frame(width: 160)
                                }
                            }
                        }
                        Text("Press the new key combination while the field is focused to update.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var schoolsTab: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("School Picker List")
                .font(.title3)
            List {
                ForEach(settings.availableSchools, id: \.self) { school in
                    Text(school)
                }
            }
            .frame(height: 180)
            HStack {
                Button("Import CSV/JSON") { importSchools() }
                Button("Reset to built-in") {
                    settings.schoolOverride = nil
                }
            }
            Spacer()
        }
        .padding(.top, 16)
    }

    private var exportTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Export by Date Range")
                .font(.title3)
            HStack {
                DatePicker("Start", selection: $exportStartDate, displayedComponents: .date)
                DatePicker("End", selection: $exportEndDate, displayedComponents: .date)
            }
            HStack {
                Button("Export CSV") { exportTickets(as: .csv) }
                Button("Export JSON") { exportTickets(as: .json) }
            }
            if let result = exportResult {
                Text(result)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.top, 16)
    }

    private func postTestMessage() {
        isPostingTest = true
        SlackPoster.post(text: "TicketHelper test OK", webhookURL: settings.slackWebhookURL) { result in
            DispatchQueue.main.async {
                isPostingTest = false
                switch result {
                case .success:
                    toastCenter.show("Test message sent", style: .success)
                case .failure(let error):
                    toastCenter.show("Slack error: \(error.localizedDescription)", style: .error)
                }
            }
        }
    }

    private func chooseLogFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Select"
        if panel.runModal() == .OK, let url = panel.url {
            settings.updateLogFolder(url)
            settings.ensureDefaultLogFolder()
        }
    }

    private func importSchools() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json, .commaSeparatedText]
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = try Data(contentsOf: url)
                if url.pathExtension.lowercased() == "json" {
                    let list = try JSONDecoder().decode([String].self, from: data)
                    settings.schoolOverride = list
                } else {
                    if let text = String(data: data, encoding: .utf8) {
                        let lines = text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
                        settings.schoolOverride = lines
                    }
                }
            } catch {
                toastCenter.show("Failed to import: \(error.localizedDescription)", style: .error)
            }
        }
    }

    private enum ExportType { case csv, json }

    private func exportTickets(as type: ExportType) {
        let tickets = loadTickets().filter { ticket in
            (ticket.createdAt >= exportStartDate.startOfDay) && (ticket.createdAt <= exportEndDate.endOfDay)
        }
        guard !tickets.isEmpty else {
            exportResult = "No tickets found for that range."
            return
        }
        let panel = NSSavePanel()
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        switch type {
        case .csv:
            panel.allowedContentTypes = [.commaSeparatedText]
            panel.nameFieldStringValue = "TicketExport.csv"
        case .json:
            panel.allowedContentTypes = [.json]
            panel.nameFieldStringValue = "TicketExport.json"
        }
        if panel.runModal() == .OK, let url = panel.url {
            do {
                switch type {
                case .csv:
                    let header = CSVLogger.header
                    let rows = tickets.map { $0.toCSVRow() }
                    let output = ([header] + rows).joined(separator: "\n")
                    try output.write(to: url, atomically: true, encoding: .utf8)
                case .json:
                    let encoder = JSONEncoder()
                    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                    try encoder.encode(tickets).write(to: url)
                }
                exportResult = "Exported \(tickets.count) tickets."
            } catch {
                exportResult = "Failed to export: \(error.localizedDescription)"
            }
        }
    }

    private func loadTickets() -> [LoggedTicket] {
        let url = settings.logFolderURL.appending(path: "tickets.csv")
        guard let data = try? String(contentsOf: url) else { return [] }
        let lines = data.components(separatedBy: .newlines)
        guard !lines.isEmpty else { return [] }
        return lines.dropFirst().compactMap { line in
            guard !line.isEmpty else { return nil }
            let columns = CSVParser.parse(line: line)
            return LoggedTicket(columns: columns)
        }
    }
}

private extension Date {
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }

    var endOfDay: Date {
        var comps = DateComponents()
        comps.day = 1
        comps.second = -1
        return Calendar.current.date(byAdding: comps, to: startOfDay) ?? self
    }
}
