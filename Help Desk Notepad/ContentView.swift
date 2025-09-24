//
//  ContentView.swift
//  Help Desk Notepad
//
//  Created by Devon Jackson on 9/23/25.
//

import SwiftUI
import AppKit
enum TestScenario: String, CaseIterable, Identifiable {
    case studentPresent = "Student present"
    case studentOmitted = "Student omitted"
    var id: String { rawValue }
}
struct ContentView: View {
    @State private var scenario: TestScenario = .studentPresent
    @State private var fillNA = true   // our default behavior for other fields
    // Base demo data
    @State private var caller   = "John Doe"
    @State private var phone    = "(757) 555-0199"
    @State private var school   = "Smithfield High"
    @State private var barcode  = "SHS-ABC-123456"
    @State private var device   = "iPad 9th Gen"
    @State private var ticket   = ""
    @State private var issue    = #"Student cannot sign into Google Classroom; error "Something went wrong." Tried on Wi-Fi and LTE, same result after restart and cache clear."#
    @State private var notes    = "Cleared Safari cache and cookies; removed profiles; verified SSO OK; escalated to Google Admin for account check. Waiting on reply."
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Formatting Test").font(.title2).fontWeight(.semibold)
                Spacer()
                Picker("Scenario", selection: $scenario) {
                    ForEach(TestScenario.allCases) { s in
                        Text(s.rawValue).tag(s)
                    }
                }
                .pickerStyle(.segmented)
            }
            Toggle("Auto-fill blanks with N/A (except Student, which is hidden when empty)", isOn: $fillNA)
            ScrollView {
                Text(buildBlock())
                    .textSelection(.enabled)
                    .font(.system(.body, design: .monospaced))
                    .padding()
                    .background(.thinMaterial)
                    .cornerRadius(8)
            }
            HStack {
                Button("Copy (exact output)") {
                    copyToClipboard(buildBlock())
                }
                .keyboardShortcut(.return, modifiers: [.command])
                Spacer()
            }
        }
        .padding(16)
    }
    private func buildBlock() -> String {
        // Student value depends on scenario
        let studentValue: String = (scenario == .studentPresent) ? "Alex Doe (123456)" : ""
        let fields: [(String, String)] = [
            ("Caller",   caller),
            ("Phone#",   TicketFormatter.formatPhone(phone)),
            ("School",   school),
            ("Barcode",  barcode),
            ("Device",   device),
            ("Ticket#",  ticket),
            ("Student",  studentValue),
            ("",         ""),
            ("Issue",    issue.trimmingCharacters(in: .whitespacesAndNewlines)),
            ("",         ""),
            ("Notes",    notes.trimmingCharacters(in: .whitespacesAndNewlines))
        ]
        return TicketFormatter.formatTicketBlock(
            fields,
            wrapWidth: 80,
            gapAfterColon: 2,
            wrapInCodeFence: true,
            fillBlanksWithNA: fillNA,
            elideIfEmpty: ["Student"] // hide Student line entirely when value is empty
        )
    }
    private func copyToClipboard(_ s: String) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(s, forType: .string)
    }
}
