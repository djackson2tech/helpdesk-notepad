import SwiftUI
import AppKit

struct ContentView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var workspace: TicketWorkspace
    @EnvironmentObject private var toastCenter: ToastCenter
    @EnvironmentObject private var dispatcher: ActionDispatcher

    @State private var isPosting = false
    @State private var isLogging = false
    @State private var hoverCompact = false

    @FocusState private var focusedField: Field?

    enum Field: Hashable {
        case caller, phone, school, barcode, device, ticket, student, issue, notes
    }

    private var logger: CSVLogger { CSVLogger(folderURL: settings.logFolderURL) }

    var body: some View {
        ZStack(alignment: .top) {
            mainContent
                .overlay(alignment: .topTrailing) {
                    FloatingWindowAccessor(isFloating: $workspace.isFloating, opacity: workspace.opacity)
                        .frame(width: 0, height: 0)
                }
            if let message = toastCenter.message {
                ToastHUD(message: message)
                    .padding(.top, 16)
            }
        }
        .frame(minWidth: workspace.compactMode ? 280 : 500, idealWidth: workspace.compactMode ? 320 : 640, minHeight: workspace.compactMode ? 160 : 520)
        .onAppear {
            configureDispatcher()
            workspace.applySettings()
            workspace.ticket.technician = TechnicianResolver.resolve()
            if !settings.selectedSchool.isEmpty {
                workspace.ticket.school = settings.selectedSchool
            }
            focusedField = .caller
        }
        .onChange(of: settings.wrapEditors) { newValue in
            workspace.wrapEditors = newValue
        }
        .onChange(of: settings.defaultOpacity) { newValue in
            workspace.opacity = newValue
        }
        .onChange(of: settings.selectedSchool) { newValue in
            if !newValue.isEmpty {
                workspace.ticket.school = newValue
            }
        }
        .onChange(of: workspace.compactMode) { newValue in
            if !newValue {
                hoverCompact = false
            }
        }
    }

    private var mainContent: some View {
        Group {
            if workspace.compactMode && !hoverCompact {
                compactPanel
            } else {
                formPanel
            }
        }
    }

    private var compactPanel: some View {
        VStack(spacing: 12) {
            Text("TicketHelper")
                .font(.headline)
            Text("Hover to expand")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(spacing: 16) {
                Button(action: copyTicket) {
                    Label("Copy", systemImage: "doc.on.doc")
                }
                Button(action: postToSlack) {
                    Label("Post", systemImage: "paperplane")
                }
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.regularMaterial)
        .cornerRadius(16)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                hoverCompact = hovering
            }
        }
        .onTapGesture {
            withAnimation {
                hoverCompact = true
            }
        }
    }

    private var formPanel: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 12) {
                    gridRow(label: "Technician", value: workspace.ticket.technician)
                    gridRow(label: "Caller", text: $workspace.ticket.caller, field: .caller)
                    gridRow(label: "Phone#", text: $workspace.ticket.phone, field: .phone)
                    GridRow(alignment: .firstTextBaseline) {
                        Text("School")
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Picker("School", selection: Binding(
                            get: { workspace.ticket.school },
                            set: { newValue in
                                workspace.updateSchoolSelection(newValue)
                            }
                        )) {
                            ForEach(settings.availableSchools, id: \.self) { school in
                                Text(school).tag(school)
                            }
                        }
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                        .focused($focusedField, equals: .school)
                    }
                    gridRow(label: "Barcode", text: $workspace.ticket.barcode, field: .barcode)
                    gridRow(label: "Device", text: $workspace.ticket.device, field: .device)
                    gridRow(label: "Ticket#", text: $workspace.ticket.ticketNumber, field: .ticket)
                    gridRow(label: "Student", text: $workspace.ticket.student, field: .student)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Issue")
                        .font(.headline)
                    WrapAwareTextEditor(text: $workspace.ticket.issue, wrapLines: workspace.wrapEditors)
                        .frame(height: 120)
                        .focused($focusedField, equals: .issue)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Notes")
                        .font(.headline)
                    WrapAwareTextEditor(text: $workspace.ticket.notes, wrapLines: workspace.wrapEditors)
                        .frame(height: 120)
                        .focused($focusedField, equals: .notes)
                }
            }
            .padding(24)
        }
        .background(Color.clear)
        .onHover { hovering in
            if workspace.compactMode {
                withAnimation { hoverCompact = hovering }
            }
        }
        .toolbar { toolbarContent }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .automatic) {
            Button(action: copyTicket) {
                Label("Copy", systemImage: "doc.on.doc")
            }
            .help("Copy formatted ticket")

            Button(action: postToSlack) {
                if isPosting {
                    ProgressView()
                        .frame(width: 16, height: 16)
                } else {
                    Label("Post to Slack", systemImage: "paperplane")
                }
            }
            .disabled(isPosting)

            Button(action: newTicket) {
                if isLogging {
                    ProgressView()
                } else {
                    Label("New Ticket", systemImage: "plus.rectangle.on.rectangle")
                }
            }
            .disabled(isLogging)

            Toggle(isOn: $workspace.isFloating) {
                Label("Always on Top", systemImage: workspace.isFloating ? "pin.fill" : "pin")
            }
            .toggleStyle(.button)

            Toggle(isOn: $workspace.compactMode) {
                Label("Compact", systemImage: workspace.compactMode ? "rectangle.compress.vertical" : "rectangle.expand.vertical")
            }
            .toggleStyle(.button)

            HStack {
                Image(systemName: "circle.lefthalf.filled")
                Slider(value: $workspace.opacity, in: 0.4...1.0)
                    .frame(width: 120)
                Image(systemName: "circle")
            }
            .frame(width: 160)

            Spacer()

            Button(action: openPreferences) {
                Label("Settings", systemImage: "gearshape")
            }
        }
    }

    private func gridRow(label: String, value: String) -> some View {
        GridRow(alignment: .firstTextBaseline) {
            Text(label)
                .frame(maxWidth: .infinity, alignment: .leading)
            TextField(label, text: .constant(value))
                .textFieldStyle(.roundedBorder)
                .disabled(true)
        }
    }

    private func gridRow(label: String, text: Binding<String>, field: Field) -> some View {
        GridRow(alignment: .firstTextBaseline) {
            Text(label)
                .frame(maxWidth: .infinity, alignment: .leading)
            TextField(label, text: text)
                .textFieldStyle(.roundedBorder)
                .focused($focusedField, equals: field)
        }
    }

    private func configureDispatcher() {
        dispatcher.bringToFront = {
            NSApp.activate(ignoringOtherApps: true)
            if let window = NSApp.windows.first {
                window.makeKeyAndOrderFront(nil)
            }
        }
        dispatcher.copyTicket = { copyTicket() }
        dispatcher.postToSlack = { postToSlack() }
        dispatcher.newTicket = { newTicket() }
        dispatcher.toggleFloating = { workspace.isFloating.toggle() }
    }

    private func openPreferences() {
        NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil)
    }

    private func currentTicket() -> Ticket {
        var ticket = workspace.ticket
        ticket.technician = TechnicianResolver.resolve()
        ticket.createdAt = Date()
        return ticket
    }

    private func copyTicket() {
        let ticket = currentTicket()
        let elide: Set<String> = settings.hideEmptyStudent ? ["Student"] : []
        let formatted = TicketFormatter.formatTicketBlock(ticket: ticket, fillBlanksWithNA: settings.fillBlanksWithNA, elideIfEmpty: elide, wrapInCodeFence: false)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(formatted, forType: .string)
        toastCenter.show("Copied to clipboard", style: .success)
    }

    private func postToSlack() {
        if settings.slackWebhookURL == "SLACK_WEBHOOK_URL_HERE" {
            toastCenter.show("Set your Slack webhook in Preferences first", style: .error)
            return
        }
        isPosting = true
        let ticket = currentTicket()
        let elide: Set<String> = settings.hideEmptyStudent ? ["Student"] : []
        let formatted = TicketFormatter.formatTicketBlock(ticket: ticket, fillBlanksWithNA: settings.fillBlanksWithNA, elideIfEmpty: elide, wrapInCodeFence: true)
        SlackPoster.post(text: formatted, webhookURL: settings.slackWebhookURL) { result in
            DispatchQueue.main.async {
                isPosting = false
                switch result {
                case .success:
                    toastCenter.show("Posted to Slack", style: .success)
                case .failure(let error):
                    toastCenter.show("Slack error: \(error.localizedDescription)", style: .error)
                }
            }
        }
    }

    private func newTicket() {
        isLogging = true
        let ticket = currentTicket()
        logger.log(ticket: ticket, fillBlanksWithNA: settings.fillBlanksWithNA, hideEmptyStudent: settings.hideEmptyStudent) { result in
            DispatchQueue.main.async {
                isLogging = false
                switch result {
                case .success(let count):
                    toastCenter.show("Ticket #\(count) saved", style: .success)
                    workspace.resetTicket()
                case .failure(let error):
                    toastCenter.show("Failed to log: \(error.localizedDescription)", style: .error)
                }
            }
        }
    }
}
