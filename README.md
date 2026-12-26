# REWORK

**Intelligent Digital Memory and Exact Workspace Restoration System for Windows**

Built in **100% x86 MASM Assembly Language**, **Irvine32**, and **Native Windows Win32 APIs** — zero C++, Python, or third-party runtime wrappers.

- **Visual Presentation Deck (PDF):** [docs/REWORK_Presentation_Deck.pdf](docs/REWORK_Presentation_Deck.pdf)

---

## Overview

When you work across multiple tools on a computer — opening network topology files (`.pkt`) in Cisco Packet Tracer, source code folders in Visual Studio Code or Visual Studio, and reference documents across different directories — your mental context disappears as soon as you shut down the machine. Weeks or months later, when you want to continue that same project, it is easy to forget:

- Where the project folder or file was saved on disk
- Which specific files were opened inside each application
- When you last worked on that project and how much active time it took

Traditional activity loggers only record generic executable names and reopen empty applications. **REWORK** solves the full problem: it runs a silent background engine after Windows login that records active applications, resolves the exact disk paths of opened project files and folders, separates active work from idle time, monitors selected directories for file changes, and lets you reopen **that exact project file or folder directly inside its target application** with a single keypress.

![REWORK Live Home Dashboard](docs/screenshots/01-home-dashboard.png)

---

## What You Can Do with REWORK

1. **Automatic Full-System Tracking (Zero Manual Setup)**
   Starts tracking active desktop applications automatically in the background with no manual path entry required. Closing the dashboard window never stops background recording.

2. **Two-Step Exact Project and File Restoration**
   - **Step 1 (Date and Application):** Browse your past history grouped cleanly by date and application (such as VS Code, Visual Studio, or Cisco Packet Tracer), or press `D` to jump to any specific date (`YYYY-MM-DD`), month (`YYYY-MM`), or year (`YYYY`).
   - **Step 2 (Exact File or Folder):** Select an application and press `Enter` to view every individual project folder or file opened inside that tool on that date. REWORK checks whether the file still exists on disk (`[READY]` vs. `[MOVED]`) and launches **only that selected project** directly inside its application.

3. **Instant Keyword and Date Search**
   Type any partial project name, filename, application name, or date in **Search and Open Project**, highlight the result, and press `Enter` to launch that exact project immediately without reopening unrelated apps.

4. **One-Click Saved Projects (Bookmarks)**
   Press `B` on any item in Past Work or Search to pin it to **Saved Projects** automatically without typing paths, or press `N` to register any custom file or folder path manually for instant one-click access.

5. **Accurate Screen-Time and Idle-Time Analytics**
   Uses `GetLastInputInfo` and monotonic `GetTickCount64` timers so periods of mouse and keyboard inactivity are counted as **Idle Time** rather than inflating your active application usage. View ranked reports across **Today**, **7-Day Week**, **This Month**, **Yearly Monthly Breakdown**, and **All-Time**.

6. **Watched Folder File History and Crash Recovery**
   Tracks `Created`, `Modified`, and `Deleted` file events inside watched user directories (`Desktop`, `Documents`, and custom project folders) using non-blocking Win32 directory notifications, and recovers interrupted sessions automatically after unexpected power loss using periodic session heartbeats.

7. **Complete Local Privacy Control**
   Operates 100% offline with local binary storage. Pause or resume recording at any time (`P`), toggle Windows login auto-startup, hide window titles, add excluded applications, or clear logs without ever touching your original files on disk.

---

## Visual Walkthrough

> For a full 10-slide executive walkthrough of the architecture and all interface screens, open the attached presentation deck: **[REWORK_Presentation_Deck.pdf](docs/REWORK_Presentation_Deck.pdf)**.

### 1. Open Past Work — Step 1: Select Date and Application
Browse multi-day or multi-year history grouped by Date and Application, complete with total active duration and a preview of projects opened inside each tool.

![Open Past Work Step 1](docs/screenshots/02-open-past-work-apps.png)

### 2. Open Past Work — Step 2: Select Particular Project or File
Drill into any application to see the exact project folders and files opened inside it, verified live on disk (`[READY]`), and press `Enter` to reopen only the highlighted item.

![Open Past Work Step 2](docs/screenshots/03-open-past-work-projects.png)

### 3. Smart Search and Single-Project Opener
Search across project names, window titles, resolved file paths, applications, or dates and launch the selected match directly.

![Smart Search](docs/screenshots/04-smart-project-search.png)

### 4. Screen-Time and Productivity Reports
Inspect real calculated active working time, system idle time, session counts, and ranked application usage distributions.

![Screen-Time Analytics](docs/screenshots/06-screen-time-analytics.png)

### 5. System, File, and Crash-Recovery Timeline
Review chronological application switches, watched folder file modifications, Windows login auto-starts, and heartbeat checkpoints.

![System and Activity Timeline](docs/screenshots/05-system-heartbeat-logs.png)

### 6. Saved Projects (One-Click Shortcuts)
Keep frequently used project folders and files pinned for instant reopening.

![Saved Projects](docs/screenshots/07-saved-project-shortcuts.png)

### 7. Settings, Auto-Startup, and Privacy Controls
Control background recording, Windows startup registration, window-title privacy, idle cutoff timers, watched folders, excluded apps, and selective data reset.

![Settings and Privacy Panel](docs/screenshots/08-settings-and-privacy.png)

---

## System Architecture

REWORK separates continuous background monitoring from the user interface by compiling two standalone 32-bit Windows executables that coordinate through atomic local binary files:

| Executable | Windows Subsystem | Responsibility |
| :--- | :--- | :--- |
| `rework_monitor.exe` | `/SUBSYSTEM:WINDOWS` | Runs invisibly in the background with zero console window. Enforces a single running instance via a named Win32 Mutex, polls foreground windows and idle state every second, resolves exact opened project paths (including binary Windows `Recent\*.lnk` target extraction), monitors watched directories, writes periodic heartbeats, and flushes records incrementally every 2 seconds. |
| `rework.exe` | `/SUBSYSTEM:CONSOLE` | Interactive CP437 box-card dashboard with sub-millisecond direct Win32 viewport clearing (`FillConsoleOutputCharacterA`) and zero-flicker 1-second live auto-refresh (`Gotoxy(0,0)`). Reads validated binary records, computes analytics, and launches selected projects via `ShellExecuteA`. |

---

## Repository Structure

```text
REWORK/
├── build.bat                        # Automated MASM assemble and link script
├── rework.exe                       # Interactive Console Dashboard executable
├── rework_monitor.exe               # Invisible Background Monitoring Daemon executable
├── README.md                        # Project documentation
├── include/
│   ├── win32_extra.inc              # Win32 API prototypes, constants, and structures
│   ├── structures.inc               # Binary record STRUCT schemas and 32-bit magic headers
│   ├── common.inc                   # Safe string routines, date math, atomic I/O, and app launcher
│   └── ui_theme.inc                 # Flicker-free CP437 box-card UI and ReadConsoleInput engine
├── src/
│   ├── dashboard_main.asm           # Entry point and 1-second live Home Menu for rework.exe
│   ├── monitor_main.asm             # Entry point and 1-second tracking loop for rework_monitor.exe
│   ├── mod_tracker.asm              # Foreground process, idle detector, and project path resolver
│   ├── mod_sessions.asm             # Binary record loader, Bubble Sort, and bookmark manager
│   ├── mod_restore.asm              # Two-step Date/App -> Project opener and Saved Projects UI
│   ├── mod_search_stats.asm         # Smart Search, 3-tab History Log, and 5-period Reports
│   ├── mod_file_watch.asm           # Non-blocking ReadDirectoryChangesW and 256-slot folder diff
│   ├── mod_sys_events.asm           # OS login/shutdown event logger and crash heartbeat recovery
│   └── mod_settings.asm             # Settings toggles, HKCU Run auto-startup, and data reset
└── docs/
    ├── REWORK_Presentation_Deck.pdf # 10-slide visual architecture and product walkthrough deck
    └── screenshots/                 # Full-HD captures of all live application screens
```

At runtime, REWORK automatically creates a local `data/` directory (excluded from Git via `.gitignore` to protect personal history) storing magic-validated binary files (`settings.dat`, `sessions.dat`, `activity.dat`, `file_history.dat`, `system_history.dat`, `workspaces.dat`, `live_status.dat`) along with automatic `.bak` safety backups and atomic `.tmp` write-and-replace protection.

---

## Quick Start

### Option 1: Run Prebuilt Binaries Directly (Windows 10 / Windows 11)

1. Clone or download this repository:
   ```powershell
   git clone https://github.com/sayabwazir/REWORK.git
   cd REWORK
   ```
2. Launch `rework.exe` (double-click in File Explorer or run `.\rework.exe`).
3. On first launch, REWORK automatically configures full-system app tracking, registers `Desktop` and `Documents` for file change monitoring, and starts `rework_monitor.exe` silently in the background.

### Option 2: Build from Source

**Prerequisites:**
- Microsoft Windows 10 or Windows 11
- **MASM (`ml.exe` and `link.exe`)** and Windows 10/11 SDK (installed via Visual Studio with *Desktop development with C++* or Visual Studio C++ Build Tools)
- **Irvine32 Library** installed at `C:\Irvine` (`Irvine32.inc`, `Irvine32.lib`, `SmallWin.inc`)

**Compile Both Executables:**
```bat
build.bat
```
`build.bat` automatically locates your Visual Studio `ml.exe` / `link.exe` toolchain and Windows SDK libraries, compiles `rework.exe` and `rework_monitor.exe`, and removes temporary `.obj` build artifacts.

---

## Core Win32 APIs and Assembly Concepts Demonstrated

- **Foreground Process & Project Resolution:** `GetForegroundWindow`, `GetWindowTextA`, `GetWindowThreadProcessId`, `OpenProcess` (`PROCESS_QUERY_LIMITED_INFORMATION`), `QueryFullProcessImageNameA`, and binary `.lnk` shortcut target scanning via `CreateFileA` / `ReadFile`.
- **Idle & Monotonic Timing:** `GetLastInputInfo`, `GetTickCount64`, and `GetLocalTime`.
- **Crash-Safe Storage & Directory Monitoring:** `WriteFile`, `SetFilePointer`, `FlushFileBuffers`, `MoveFileExA` (atomic `.tmp` replacement), `CopyFileA`, `ReadDirectoryChangesW`, `FindFirstFileA`, and `FindNextFileA`.
- **Process Coordination, Auto-Startup & Restoration:** `CreateMutexA`, `OpenMutexA`, `SetConsoleCtrlHandler`, `RegOpenKeyExA`, `RegSetValueExA`, `RegDeleteValueA`, and `ShellExecuteA`.
- **Low-Level Assembly Engineering:** 127 modular `stdcall` procedures (`PROC` / `PROTO` / `INVOKE`), stack-allocated `LOCAL` frames, 9 structured binary record types (`STRUCT`), base-displacement addressing, in-place Assembly Bubble Sort, case-insensitive multi-field substring search, and sub-millisecond direct Win32 console buffer output.

---

## Privacy and Safety Principles

- **100% Offline & Local:** REWORK makes zero network requests and requires no internet connection.
- **No Invasive Capture:** Never records keystrokes, passwords, clipboard data, screenshots, or private document contents.
- **Non-Destructive Restoration:** Reopening a project or clearing REWORK logs never alters or deletes your original project files on disk.

---

## License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.

