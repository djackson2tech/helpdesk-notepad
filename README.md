# TicketHelper

TicketHelper is a floating, always-on-top macOS SwiftUI utility tailored for help desk teams. It keeps a structured ticket form at your fingertips, formats the results with perfect monospace alignment, copies plain text to the clipboard, posts code-fenced blocks to Slack, and prepends finished tickets to a searchable CSV log.

## Features

- Floating window with optional compact HUD mode and adjustable opacity.
- Deterministic tab order across all ticket fields.
- Automatic technician name detection from the current macOS user account.
- Smart phone formatter plus configurable handling for blank fields (auto-fill `N/A` or leave empty).
- Slack incoming webhook integration with code-fenced ticket blocks.
- CSV logging with newest ticket on top and export to CSV or JSON by date range.
- Preferences for school lists, storage location, hotkeys, menu bar/Dock visibility, editor wrapping, and more.
- Global hotkeys (⌥A, ⌘⏎, ⌥⌘S, ⌥⌘N, ⌥⌘T by default) to summon the window and run actions from anywhere.

## Getting Started

1. Open `Help Desk Notepad.xcodeproj` in Xcode 15 (or newer) on macOS 13+.
2. Build and run the **TicketHelper** target.
3. On first launch, open **Preferences** (`⌘,`) and configure:
   - **Slack Webhook URL** – paste your incoming webhook endpoint.
   - **Log Folder** – defaults to `~/Documents/TicketHelper/`; choose another folder if needed.
   - **School List** – import a CSV/JSON override if your district has a custom roster.
   - **Hotkeys** – click each recorder and press the new key combination.
   - Any other behavior or appearance settings.

## Daily Use

1. TicketHelper resolves the **Technician** field automatically from the logged-in macOS account.
2. Fill in Caller, Phone#, School, Barcode, Device, Ticket#, Student, Issue, and Notes. The editor fields support optional word wrapping (toggle in Preferences).
3. Click **Copy** to copy the plain text block to the clipboard, **Post to Slack** to send the code-fenced block through your webhook, or **New Ticket** to log and clear the form.
4. When **New Ticket** succeeds, the ticket is prepended to `tickets.csv`, the counter increments, and the form resets while preserving the last-selected school.

### Formatting Rules Recap

- Single-line fields are aligned so all colons and values line up in monospaced output.
- Issue and Notes print as labeled sections with a blank line before each and a 4-space indent on every line.
- Student is fully omitted when blank and the “Hide empty Student line” toggle is on.
- Phone numbers with 10 digits become `(xxx) xxx-xxxx`; five-digit extensions stay as entered; everything else is trimmed but not reformatted.
- “Copy” keeps plain text, while “Post to Slack” wraps the exact same content in triple backticks.

## Logging & Export

- TicketHelper writes to `tickets.csv` in the chosen log folder. The header is:
  ```
  CompletedCount,Technician,Caller,Phone,School,Barcode,Device,Ticket,Student,Issue,Notes,CreatedAt
  ```
- Each ticket row replaces Issue/Notes newlines with spaces and appends an ISO-8601 timestamp.
- The log is always rewritten so the most recent ticket appears first.
- Use **Preferences → Export** to filter by date range and export to CSV or JSON.

## School List Management

- TicketHelper ships with an Isle of Wight County Schools roster.
- Import a CSV/JSON override from Preferences to replace the picker list (resets are one click away).
- The last picked school is persisted per user with `@AppStorage("selectedSchool")`.

## Accessibility & Optional Paste

TicketHelper includes an option to enable Accessibility-based pasting into the frontmost app. This is **off by default** and requires granting Accessibility permission in System Settings → Privacy & Security → Accessibility if you choose to enable it.

## Security Warning

**Never share your Slack webhook URL publicly (e.g., GitHub, screenshots, chats). Anyone with the URL can post into that channel. If exposed, delete & recreate the webhook immediately.**

## Screenshots

> _Add screenshots of the main window, compact mode, and Preferences here._

