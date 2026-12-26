; REWORK - src\dashboard_main.asm

OPTION CASEMAP:NONE

INCLUDE Irvine32.inc
INCLUDE win32_extra.inc
INCLUDE structures.inc
INCLUDE common.inc
INCLUDE ui_theme.inc
INCLUDE mod_tracker.asm
INCLUDE mod_sessions.asm
INCLUDE mod_search_stats.asm
INCLUDE mod_restore.asm
INCLUDE mod_settings.asm

HOME_MENU_COUNT         = 7

.data
szConsoleWinTitle       BYTE "REWORK - Intelligent Digital Memory & Workspace Restoration System", 0

szHomeTopTitle          BYTE "REWORK - DIGITAL MEMORY & WORKSPACE RESTORER", 0
szHomeTopRight          BYTE "Live Auto-Refresh ON", 0

szCardStatusTitle       BYTE "SYSTEM STATUS & TODAY SUMMARY", 0
szBadgeRecOn            BYTE " RECORDING ON (FULL SYSTEM) ", 0
szBadgeRecPaused        BYTE " RECORDING PAUSED BY USER   ", 0
szBadgeRecOff           BYTE " RECORDING STOPPED          ", 0

szFmtTodayStats         BYTE "  Active: %-10s |  Idle: %-10s |  Sessions: %u", 0
szFmtScopeLine          BYTE "Multi-Year History: All PC Apps Auto-Tracked + %u Watched Folders", 0

szCardTodayApps         BYTE "TODAY'S LIVE SYSTEM ACTIVITY (Auto-Updating Every Second)", 0
szFmtLatestTime         BYTE "Latest Switch: %02u:%02u  ", 0
szWaitingSwitchLine     BYTE "Latest Switch: Waiting for foreground app activity...", 0

szCardMainMenu          BYTE "MAIN MENU (Use [Up/Down] Arrows + [Enter], or Press [1-6])", 0

szMenuOpt0              BYTE "[1] Open Past Work          - Pick Date & App (Cisco, VS Code) -> open project", 0
szMenuOpt1              BYTE "[2] Search & Open Project   - Type file/project name (Static Routing) & open", 0
szMenuOpt2              BYTE "[3] Activity History Log    - Full list of opened apps, files & login times", 0
szMenuOpt3              BYTE "[4] Screen-Time Reports     - Today, Weekly, Monthly & Yearly usage charts", 0
szMenuOpt4              BYTE "[5] Saved Projects          - Save important project files/folders for 1-click", 0
szMenuOpt5              BYTE "[6] Settings & Clear Data   - Pause/Resume, Auto-Start, Folders & Full Reset", 0
szMenuOpt6              BYTE "[0] Exit                    - Close window (Background recording stays ON)", 0

g_HomeMenuPtrs          DWORD OFFSET szMenuOpt0, OFFSET szMenuOpt1, OFFSET szMenuOpt2, \
                              OFFSET szMenuOpt3, OFFSET szMenuOpt4, OFFSET szMenuOpt5, \
                              OFFSET szMenuOpt6

szHomeFooterBar         BYTE " [Up/Down] Move     [Enter or 1-6] Open     [P] Pause/Resume     [Esc] Exit", 0

.code

RenderHomeDashboard PROC USES eax ebx edx esi,
    selectedRow:DWORD,
    bClearScreen:DWORD

    LOCAL todayKey:DWORD
    LOCAL totSec:DWORD
    LOCAL actSec:DWORD
    LOCAL idlSec:DWORD
    LOCAL sessCnt:DWORD
    LOCAL appsActSec:DWORD
    LOCAL isAlive:DWORD
    LOCAL durAct[24]:BYTE
    LOCAL durIdl[24]:BYTE
    LOCAL lineBuf[512]:BYTE
    LOCAL iIdx:DWORD
    LOCAL hr:DWORD
    LOCAL mn:DWORD

    INVOKE ReloadAllHistoryData
    INVOKE SortSessionsByDateDesc
    INVOKE GetTodayDateKey
    mov todayKey, eax

    INVOKE SumSessionsInDateRange, todayKey, todayKey, ADDR totSec, ADDR actSec, ADDR idlSec, ADDR sessCnt
    INVOKE AggregateAppsInDateRange, todayKey, todayKey
    mov appsActSec, eax
    cmp actSec, 0
    jne @drawTop
    mov eax, appsActSec
    mov actSec, eax

@drawTop:
    INVOKE UiDrawTopRibbonMode, ADDR szHomeTopTitle, ADDR szHomeTopRight, bClearScreen

    INVOKE UiCardTop, ADDR szCardStatusTitle
    INVOKE UiCardLeft

    INVOKE IsMonitorRunningLive
    mov isAlive, eax
    test eax, eax
    jz  @badgeOff
    cmp g_Settings.monitoringState, MON_STATE_PAUSED
    je  @badgePaused
    cmp g_Settings.monitoringState, MON_STATE_STOPPED
    je  @badgeOff

    INVOKE UiSetAttr, CLR_BADGE_ACTIVE
    mov edx, OFFSET szBadgeRecOn
    call WriteString
    jmp @statsRight

@badgePaused:
    INVOKE UiSetAttr, CLR_BADGE_PAUSED
    mov edx, OFFSET szBadgeRecPaused
    call WriteString
    jmp @statsRight

@badgeOff:
    INVOKE UiSetAttr, CLR_BADGE_STOPPED
    mov edx, OFFSET szBadgeRecOff
    call WriteString

@statsRight:
    INVOKE UiSetAttr, CLR_WHITE
    INVOKE FormatDurationStr, actSec, ADDR durAct
    INVOKE FormatDurationStr, idlSec, ADDR durIdl
    INVOKE wsprintf, ADDR lineBuf, ADDR szFmtTodayStats, ADDR durAct, ADDR durIdl, sessCnt
    INVOKE WritePaddedString, ADDR lineBuf, 46
    INVOKE UiCardRight

    INVOKE wsprintf, ADDR lineBuf, ADDR szFmtScopeLine, g_Settings.monitoredFolderCount
    INVOKE UiCardTextLine, ADDR lineBuf, CLR_DIM
    INVOKE UiCardBottom

    INVOKE UiCardTop, ADDR szCardTodayApps
    INVOKE RenderCardAppStatRowsFixed, appsActSec, 4, 1
    INVOKE UiCardDivider

    cmp g_MemActivityCount, 0
    jne @showLatestAct
    INVOKE UiCardTextLine, ADDR szWaitingSwitchLine, CLR_DIM
    jmp @closeTodayCard

@showLatestAct:
    mov eax, g_MemActivityCount
    dec eax
    imul eax, SIZEOF ACTIVITY_RECORD
    lea esi, g_MemActivities
    add esi, eax
    movzx eax, (ACTIVITY_RECORD PTR [esi]).endHour
    mov hr, eax
    movzx eax, (ACTIVITY_RECORD PTR [esi]).endMinute
    mov mn, eax

    INVOKE wsprintf, ADDR lineBuf, ADDR szFmtLatestTime, hr, mn
    INVOKE SafeStrCat, ADDR lineBuf, ADDR (ACTIVITY_RECORD PTR [esi]).appName, 500
    INVOKE SafeStrCat, ADDR lineBuf, ADDR szDashSep, 500
    INVOKE SafeStrCat, ADDR lineBuf, ADDR (ACTIVITY_RECORD PTR [esi]).windowTitle, 500
    INVOKE UiCardTextLine, ADDR lineBuf, CLR_ACCENT

@closeTodayCard:
    INVOKE UiCardBottom

    INVOKE UiCardTop, ADDR szCardMainMenu
    mov iIdx, 0
@menuLoop:
    mov eax, iIdx
    cmp eax, HOME_MENU_COUNT
    jae @endMenuCard

    mov edx, g_HomeMenuPtrs[eax * 4]
    mov ebx, 0
    cmp eax, selectedRow
    jne @emitMenuRow
    mov ebx, 1
@emitMenuRow:
    INVOKE UiDrawMenuRow, edx, ebx
    inc iIdx
    jmp @menuLoop

@endMenuCard:
    INVOKE UiCardBottom
    INVOKE UiDrawFooterBar, ADDR szHomeFooterBar
    ret
RenderHomeDashboard ENDP

main PROC
    LOCAL selRow:DWORD
    LOCAL needClear:DWORD

    INVOKE AnchorAppDirectory
    INVOKE SetConsoleTitle, ADDR szConsoleWinTitle
    INVOKE UiInitConsole

    INVOKE AutoEnsureWholeSystemConfig

    cmp g_Settings.monitoringState, MON_STATE_STOPPED
    je  @initCursor
    INVOKE EnsureBackgroundMonitorStarted

@initCursor:
    mov selRow, 0
    mov needClear, 1

@homeLoop:
    INVOKE RenderHomeDashboard, selRow, needClear
    mov needClear, 0

    INVOKE UiWaitKeyTimeout, 1000
    test eax, eax
    jz  @homeLoop

    cmp eax, VK_ESCAPE
    je  @cleanExit
    cmp edx, '0'
    je  @cleanExit
    cmp edx, 'P'
    je  @quickPauseToggle
    cmp eax, VK_UP
    je  @navUp
    cmp eax, VK_DOWN
    je  @navDown
    cmp eax, VK_RETURN
    je  @openSelected

    cmp edx, '1'
    jb  @homeLoop
    cmp edx, '6'
    ja  @homeLoop
    sub edx, '1'
    mov selRow, edx
    jmp @openSelected

@navUp:
    cmp selRow, 0
    je  @wrapLast
    dec selRow
    jmp @homeLoop
@wrapLast:
    mov selRow, (HOME_MENU_COUNT - 1)
    jmp @homeLoop

@navDown:
    cmp selRow, (HOME_MENU_COUNT - 1)
    je  @wrapFirst
    inc selRow
    jmp @homeLoop
@wrapFirst:
    mov selRow, 0
    jmp @homeLoop

@quickPauseToggle:
    INVOKE LoadSettingsFromDisk
    cmp g_Settings.monitoringState, MON_STATE_RUNNING
    je  @pauseIt
    mov g_Settings.monitoringState, MON_STATE_RUNNING
    INVOKE SaveSettingsToDisk
    INVOKE EnsureBackgroundMonitorStarted
    jmp @homeLoop
@pauseIt:
    mov g_Settings.monitoringState, MON_STATE_PAUSED
    INVOKE SaveSettingsToDisk
    jmp @homeLoop

@openSelected:
    mov needClear, 1
    mov eax, selRow
    cmp eax, 0
    je  @goRestore
    cmp eax, 1
    je  @goSearch
    cmp eax, 2
    je  @goTimeline
    cmp eax, 3
    je  @goReports
    cmp eax, 4
    je  @goWorkspaces
    cmp eax, 5
    je  @goSettings
    jmp @cleanExit

@goRestore:
    INVOKE MenuWorkspaceRestoreScreen
    jmp @homeLoop

@goTimeline:
    INVOKE MenuActivityTimelineScreen
    jmp @homeLoop

@goReports:
    INVOKE MenuScreenTimeReportsScreen
    jmp @homeLoop

@goSearch:
    INVOKE MenuSmartSearchScreen
    jmp @homeLoop

@goWorkspaces:
    INVOKE MenuWorkspacesScreen
    jmp @homeLoop

@goSettings:
    INVOKE MenuSettingsPrivacyScreen
    jmp @homeLoop

@cleanExit:
    INVOKE UiSetCursorVisible, TRUE
    INVOKE UiSetAttr, CLR_DEFAULT
    INVOKE UiFastClearScreen
    INVOKE ExitProcess, 0
main ENDP

END main
