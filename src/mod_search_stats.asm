; REWORK - src\mod_search_stats.asm

MAX_SEARCH_HITS         = 512

SEARCH_HIT_ENTRY STRUCT
    hitKind             DWORD ?
    dateKey             DWORD ?
    hour                WORD ?
    minute              WORD ?
    durationSec         DWORD ?
    appName             BYTE MAX_NAME_LEN DUP(?)
    titleText           BYTE MAX_TITLE_LEN DUP(?)
    exePath             BYTE MAX_PATH_LEN DUP(?)
    projectPath         BYTE MAX_PATH_LEN DUP(?)
SEARCH_HIT_ENTRY ENDS

.data
g_AppStats              APP_STAT_ENTRY MAX_APP_STATS DUP(<>)
g_AppStatCount          DWORD 0
g_SwapAppStatTmp        APP_STAT_ENTRY <>

g_SearchHits            SEARCH_HIT_ENTRY MAX_SEARCH_HITS DUP(<>)
g_SearchHitCount        DWORD 0

g_MonthActiveSec        DWORD 13 DUP(0)
g_MonthIdleSec          DWORD 13 DUP(0)
g_MonthSessCnt          DWORD 13 DUP(0)

szTlRibbonTitle         BYTE "REWORK - FULL SYSTEM ACTIVITY TIMELINE", 0
szTlTab1Right           BYTE "Tab 1/3: Applications", 0
szTlTab2Right           BYTE "Tab 2/3: Monitored Files", 0
szTlTab3Right           BYTE "Tab 3/3: System Events", 0

szTlTabsBar1            BYTE " > [1] APPLICATIONS USED     [2] FILE CHANGES          [3] SYSTEM LOGS", 0
szTlTabsBar2            BYTE "   [1] APPLICATIONS USED   > [2] FILE CHANGES          [3] SYSTEM LOGS", 0
szTlTabsBar3            BYTE "   [1] APPLICATIONS USED     [2] FILE CHANGES        > [3] SYSTEM LOGS", 0

szTlCardApps            BYTE "CHRONOLOGICAL APPLICATION ACTIVITY (Newest First)", 0
szTlCardFiles           BYTE "FILE CHANGES IN DESKTOP, DOCUMENTS & MONITORED FOLDERS", 0
szTlCardSys             BYTE "WINDOWS LOGIN, HEARTBEAT & SHUTDOWN RECOVERY LOGS", 0
szTlEmptyApps           BYTE "No application transitions recorded yet. Switch between apps to record!", 0
szTlEmptyFiles          BYTE "No file changes recorded yet. Create or edit a file on Desktop/Documents!", 0
szTlEmptySys            BYTE "No system events recorded yet.", 0
szTlFooter              BYTE " [Left/Right or 1-3] Switch Tab    [Up/Down] Scroll    [R] Refresh    [Esc] Back", 0

szSysTypeLogin          BYTE "AUTO_LOGIN ", 0
szSysTypeStart          BYTE "STARTED    ", 0
szSysTypePause          BYTE "PAUSED     ", 0
szSysTypeResume         BYTE "RESUMED    ", 0
szSysTypeStop           BYTE "STOPPED    ", 0
szSysTypeShutdown       BYTE "SHUTDOWN   ", 0
szSysTypeUnexpected     BYTE "RECOVERED! ", 0
szSysTypeHeartbeat      BYTE "HEARTBEAT  ", 0
szSysTypeRestart        BYTE "OS_REBOOT  ", 0

szRptRibbonTitle        BYTE "REWORK - SCREEN-TIME & PRODUCTIVITY REPORTS", 0
szRptTabs1              BYTE " > [1] TODAY    [2] 7-DAY WEEK    [3] THIS MONTH    [4] YEARLY    [5] ALL-TIME", 0
szRptTabs2              BYTE "   [1] TODAY  > [2] 7-DAY WEEK    [3] THIS MONTH    [4] YEARLY    [5] ALL-TIME", 0
szRptTabs3              BYTE "   [1] TODAY    [2] 7-DAY WEEK  > [3] THIS MONTH    [4] YEARLY    [5] ALL-TIME", 0
szRptTabs4              BYTE "   [1] TODAY    [2] 7-DAY WEEK    [3] THIS MONTH  > [4] YEARLY    [5] ALL-TIME", 0
szRptTabs5              BYTE "   [1] TODAY    [2] 7-DAY WEEK    [3] THIS MONTH    [4] YEARLY  > [5] ALL-TIME", 0

szRptCardOverview       BYTE "SUMMARY METRICS (Calculated from Actual Saved Records)", 0
szRptCardApps           BYTE "TOP APPLICATIONS & USAGE DISTRIBUTION", 0
szRptCardYearMonths     BYTE "MONTHLY BREAKDOWN (JAN - DEC)", 0
szRptFooter             BYTE " [Left/Right or 1-5] Switch Period   [D] Pick Specific Date   [R] Refresh   [Esc] Back", 0

szFmtRptPeriod          BYTE "Period Covered      : %s", 0
szFmtRptRange           BYTE "Period Covered      : %s  ->  %s", 0
szFmtRptActiveIdle      BYTE "Active Working Time : %-14s |   System Idle Time : %-14s", 0
szFmtRptSessionsAvg     BYTE "Recorded Sessions   : %-14u |   Top Application  : %-22s", 0
szFmtPct3               BYTE "%3u%% ", 0
szRptNoneApp            BYTE "(None yet)", 0
szPromptCustomDate      BYTE "  Enter Date (YYYY-MM-DD): ", 0

szSrchRibbon            BYTE "REWORK - SEARCH & OPEN PROJECT / FILE", 0
szSrchRight             BYTE "Exact Project Opener", 0
szSrchCardPrompt        BYTE "TYPE ANY PROJECT NAME, FILE NAME, APP NAME, OR DATE", 0
szSrchHintLine          BYTE "Examples: Static Routing, CN, CustomerSupportDSA, VS Code, 2026-12-18", 0
szSrchInputLbl          BYTE "  Search: ", 0
szSrchCardSummary       BYTE "STATUS & SUMMARY", 0
szSrchCardHits          BYTE "SELECT PROJECT & PRESS [Enter] TO OPEN  ([B] Save to My Projects)", 0
szSrchFooter            BYTE " [Up/Down] Select    [Enter] OPEN THIS PROJECT    [B] Save Project    [S] New Search    [Esc] Back", 0
szFmtSrchSummary        BYTE "Matches: %u  (Item #%u)   |   Total Time: %s   |   Latest Date: %s", 0
szFmtSrchLaunchedOk     BYTE "Opened: %s  (Only this selected project was launched!)", 0
szSrchLaunchErr         BYTE "Cannot open: File or folder is no longer available at that path.", 0
szNoSearchHits          BYTE "No matching projects, apps, or files found. Press [S] to search again.", 0

szFmtHitAppPrefix       BYTE "%s %02u:%02u  %-20s -> ", 0
szFmtHitFilePrefix      BYTE "%s %02u:%02u  [File]               -> ", 0
szDashSep               BYTE " - ", 0

szFmtTimelinePrefix     BYTE "%s %02u:%02u  %-10s ", 0
szFmtFileTlPrefix       BYTE "%s %02u:%02u  %-9s ", 0
szFmtSysTlPrefix        BYTE "%s %02u:%02u  %-12s ", 0
szFmtYearMonthPrefix    BYTE "%04u-%02u   %3u Sess   Act: %-11s  Idle: %-11s ", 0

.code

GetTodayDateKey PROC
    LOCAL stNow:SYSTEMTIME
    LOCAL yr:DWORD
    LOCAL mo:DWORD
    LOCAL dy:DWORD

    INVOKE GetLocalTime, ADDR stNow
    movzx eax, stNow.wYear
    mov yr, eax
    movzx eax, stNow.wMonth
    mov mo, eax
    movzx eax, stNow.wDay
    mov dy, eax
    INVOKE MakeDateKey, yr, mo, dy
    ret
GetTodayDateKey ENDP

SortAppStatsByDurationDesc PROC USES eax ebx ecx esi edi
    LOCAL outerCnt:DWORD
    LOCAL innerCnt:DWORD

    mov eax, g_AppStatCount
    cmp eax, 2
    jb  @done
    dec eax
    mov outerCnt, eax

@outer:
    cmp outerCnt, 0
    je  @done
    mov eax, outerCnt
    mov innerCnt, eax
    lea esi, g_AppStats

@inner:
    cmp innerCnt, 0
    je  @nextOuter
    lea edi, [esi + SIZEOF APP_STAT_ENTRY]

    mov eax, (APP_STAT_ENTRY PTR [esi]).totalActiveSec
    mov ebx, (APP_STAT_ENTRY PTR [edi]).totalActiveSec
    cmp eax, ebx
    jae @keepOrder

    INVOKE CopyMemoryBuf, ADDR g_SwapAppStatTmp, esi, SIZEOF APP_STAT_ENTRY
    INVOKE CopyMemoryBuf, esi, edi, SIZEOF APP_STAT_ENTRY
    INVOKE CopyMemoryBuf, edi, ADDR g_SwapAppStatTmp, SIZEOF APP_STAT_ENTRY

@keepOrder:
    add esi, SIZEOF APP_STAT_ENTRY
    dec innerCnt
    jmp @inner

@nextOuter:
    dec outerCnt
    jmp @outer

@done:
    ret
SortAppStatsByDurationDesc ENDP

AggregateAppsInDateRange PROC USES ebx edx esi edi,
    minDate:DWORD,
    maxDate:DWORD

    LOCAL actIdx:DWORD
    LOCAL statIdx:DWORD
    LOCAL sumActiveSec:DWORD

    mov g_AppStatCount, 0
    mov sumActiveSec, 0
    mov actIdx, 0
    lea esi, g_MemActivities

@actLoop:
    mov eax, actIdx
    cmp eax, g_MemActivityCount
    jae @sortNow

    mov eax, (ACTIVITY_RECORD PTR [esi]).dateKey
    cmp eax, minDate
    jb  @nextAct
    cmp eax, maxDate
    ja  @nextAct

    mov eax, (ACTIVITY_RECORD PTR [esi]).activeDurationSec
    add sumActiveSec, eax

    mov statIdx, 0
    lea edi, g_AppStats
@findStat:
    mov eax, statIdx
    cmp eax, g_AppStatCount
    jae @createNewStat

    INVOKE StrEqualsI, ADDR (APP_STAT_ENTRY PTR [edi]).exeName, ADDR (ACTIVITY_RECORD PTR [esi]).exeName
    test eax, eax
    jnz @accumulateStat

    add edi, SIZEOF APP_STAT_ENTRY
    inc statIdx
    jmp @findStat

@accumulateStat:
    mov eax, (ACTIVITY_RECORD PTR [esi]).activeDurationSec
    add (APP_STAT_ENTRY PTR [edi]).totalActiveSec, eax
    inc (APP_STAT_ENTRY PTR [edi]).switchCount

    mov eax, (ACTIVITY_RECORD PTR [esi]).dateKey
    cmp eax, (APP_STAT_ENTRY PTR [edi]).lastUsedDateKey
    jbe @nextAct
    mov (APP_STAT_ENTRY PTR [edi]).lastUsedDateKey, eax
    jmp @nextAct

@createNewStat:
    cmp g_AppStatCount, MAX_APP_STATS
    jae @nextAct

    INVOKE ZeroMemoryBuf, edi, SIZEOF APP_STAT_ENTRY
    mov eax, (ACTIVITY_RECORD PTR [esi]).activeDurationSec
    mov (APP_STAT_ENTRY PTR [edi]).totalActiveSec, eax
    mov (APP_STAT_ENTRY PTR [edi]).switchCount, 1
    mov eax, (ACTIVITY_RECORD PTR [esi]).dateKey
    mov (APP_STAT_ENTRY PTR [edi]).lastUsedDateKey, eax
    INVOKE SafeStrCopy, ADDR (APP_STAT_ENTRY PTR [edi]).appName, ADDR (ACTIVITY_RECORD PTR [esi]).appName, MAX_NAME_LEN
    INVOKE SafeStrCopy, ADDR (APP_STAT_ENTRY PTR [edi]).exeName, ADDR (ACTIVITY_RECORD PTR [esi]).exeName, MAX_NAME_LEN
    INVOKE SafeStrCopy, ADDR (APP_STAT_ENTRY PTR [edi]).exePath, ADDR (ACTIVITY_RECORD PTR [esi]).exePath, MAX_PATH_LEN
    inc g_AppStatCount

@nextAct:
    add esi, SIZEOF ACTIVITY_RECORD
    inc actIdx
    jmp @actLoop

@sortNow:
    INVOKE SortAppStatsByDurationDesc
    mov eax, sumActiveSec
    ret
AggregateAppsInDateRange ENDP

SumSessionsInDateRange PROC USES eax ebx edx esi,
    minDate:DWORD,
    maxDate:DWORD,
    pOutTotalSec:PTR DWORD,
    pOutActiveSec:PTR DWORD,
    pOutIdleSec:PTR DWORD,
    pOutCount:PTR DWORD

    LOCAL sIdx:DWORD
    LOCAL totS:DWORD
    LOCAL actS:DWORD
    LOCAL idlS:DWORD
    LOCAL cntS:DWORD

    mov totS, 0
    mov actS, 0
    mov idlS, 0
    mov cntS, 0
    mov sIdx, 0
    lea esi, g_MemSessions

@lp:
    mov eax, sIdx
    cmp eax, g_MemSessionCount
    jae @storeOut
    mov eax, (SESSION_RECORD PTR [esi]).dateKey
    cmp eax, minDate
    jb  @nxt
    cmp eax, maxDate
    ja  @nxt

    mov eax, (SESSION_RECORD PTR [esi]).totalDurationSec
    add totS, eax
    mov eax, (SESSION_RECORD PTR [esi]).activeDurationSec
    add actS, eax
    mov eax, (SESSION_RECORD PTR [esi]).idleDurationSec
    add idlS, eax
    inc cntS
@nxt:
    add esi, SIZEOF SESSION_RECORD
    inc sIdx
    jmp @lp

@storeOut:
    mov edx, pOutTotalSec
    mov eax, totS
    mov [edx], eax
    mov edx, pOutActiveSec
    mov eax, actS
    mov [edx], eax
    mov edx, pOutIdleSec
    mov eax, idlS
    mov [edx], eax
    mov edx, pOutCount
    mov eax, cntS
    mov [edx], eax
    ret
SumSessionsInDateRange ENDP

RenderCardAppStatRowsFixed PROC USES eax ebx edx esi,
    grandTotalSec:DWORD,
    maxRows:DWORD,
    padFixedRows:DWORD

    LOCAL idx:DWORD
    LOCAL pctVal:DWORD
    LOCAL durBuf[24]:BYTE
    LOCAL pctBuf[16]:BYTE
    LOCAL swBuf[24]:BYTE

    cmp g_AppStatCount, 0
    jne @hasApps
    INVOKE UiCardTextLine, ADDR szTlEmptyApps, CLR_DIM
    cmp padFixedRows, 1
    jne @done
    mov idx, 1
@padEmptyLp:
    mov eax, idx
    cmp eax, maxRows
    jae @done
    INVOKE UiCardTextLine, ADDR szEmptyStr, CLR_DEFAULT
    inc idx
    jmp @padEmptyLp

@hasApps:
    mov idx, 0
    lea esi, g_AppStats
@rowLp:
    mov eax, idx
    cmp eax, g_AppStatCount
    jae @padTail
    cmp eax, maxRows
    jae @done

    INVOKE UiCardLeft
    INVOKE UiSetAttr, CLR_WHITE
    INVOKE WritePaddedString, ADDR (APP_STAT_ENTRY PTR [esi]).appName, 22

    INVOKE UiSetAttr, CLR_OK
    INVOKE FormatDurationStr, (APP_STAT_ENTRY PTR [esi]).totalActiveSec, ADDR durBuf
    INVOKE WritePaddedString, ADDR durBuf, 13

    mov pctVal, 0
    cmp grandTotalSec, 0
    je  @drawBar
    mov eax, (APP_STAT_ENTRY PTR [esi]).totalActiveSec
    imul eax, 100
    xor edx, edx
    div grandTotalSec
    mov pctVal, eax

@drawBar:
    INVOKE UiSetAttr, CLR_DEFAULT
    INVOKE wsprintf, ADDR pctBuf, ADDR szFmtPct3, pctVal
    INVOKE WritePaddedString, ADDR pctBuf, 6
    INVOKE UiDrawBlockBar12, pctVal

    mov al, ' '
    call WriteChar
    call WriteChar
    INVOKE UiSetAttr, CLR_DIM
    INVOKE FormatDateKeyStr, (APP_STAT_ENTRY PTR [esi]).lastUsedDateKey, ADDR swBuf
    INVOKE WritePaddedString, ADDR swBuf, 19
    INVOKE UiCardRight

    add esi, SIZEOF APP_STAT_ENTRY
    inc idx
    jmp @rowLp

@padTail:
    cmp padFixedRows, 1
    jne @done
@padTailLp:
    mov eax, idx
    cmp eax, maxRows
    jae @done
    INVOKE UiCardTextLine, ADDR szEmptyStr, CLR_DEFAULT
    inc idx
    jmp @padTailLp

@done:
    ret
RenderCardAppStatRowsFixed ENDP

GetSysEventTypeLabel PROC evtType:DWORD
    mov eax, evtType
    cmp eax, SYSEVT_LOGIN_AUTOSTART
    je  @l1
    cmp eax, SYSEVT_MON_STARTED
    je  @l2
    cmp eax, SYSEVT_MON_PAUSED
    je  @l3
    cmp eax, SYSEVT_MON_RESUMED
    je  @l4
    cmp eax, SYSEVT_MON_STOPPED
    je  @l5
    cmp eax, SYSEVT_SHUTDOWN_SIGNAL
    je  @l6
    cmp eax, SYSEVT_UNEXPECTED_TERM
    je  @l7
    cmp eax, SYSEVT_RESTART_DETECTED
    je  @l9
    mov eax, OFFSET szSysTypeHeartbeat
    ret
@l1:
    mov eax, OFFSET szSysTypeLogin
    ret
@l2:
    mov eax, OFFSET szSysTypeStart
    ret
@l3:
    mov eax, OFFSET szSysTypePause
    ret
@l4:
    mov eax, OFFSET szSysTypeResume
    ret
@l5:
    mov eax, OFFSET szSysTypeStop
    ret
@l6:
    mov eax, OFFSET szSysTypeShutdown
    ret
@l7:
    mov eax, OFFSET szSysTypeUnexpected
    ret
@l9:
    mov eax, OFFSET szSysTypeRestart
    ret
GetSysEventTypeLabel ENDP

MenuActivityTimelineScreen PROC USES eax ebx edx esi
    LOCAL activeTab:DWORD
    LOCAL scrollOff:DWORD
    LOCAL totalRows:DWORD
    LOCAL shown:DWORD
    LOCAL recIdx:DWORD
    LOCAL dtBuf[16]:BYTE
    LOCAL durBuf[20]:BYTE
    LOCAL lineBuf[512]:BYTE
    LOCAL hr:DWORD
    LOCAL mn:DWORD

    mov activeTab, 1
    mov scrollOff, 0

@reloadTl:
    INVOKE ReloadAllHistoryData

@renderTl:
    cmp activeTab, 2
    je  @hdrTab2
    cmp activeTab, 3
    je  @hdrTab3

    INVOKE UiDrawTopRibbon, ADDR szTlRibbonTitle, ADDR szTlTab1Right
    INVOKE UiCardTop, ADDR szTlCardApps
    INVOKE UiCardTextLine, ADDR szTlTabsBar1, CLR_ACCENT
    INVOKE UiCardDivider

    mov eax, g_MemActivityCount
    mov totalRows, eax
    test eax, eax
    jnz @drawAppsList
    INVOKE UiCardTextLine, ADDR szTlEmptyApps, CLR_WARN
    jmp @finishTlCard

@drawAppsList:
    mov shown, 0
    mov eax, g_MemActivityCount
    dec eax
    cmp scrollOff, eax
    jbe @sc1Ok
    mov scrollOff, eax
@sc1Ok:
    sub eax, scrollOff
    mov recIdx, eax

@appRowLp:
    cmp shown, 14
    jae @finishTlCard
    mov eax, recIdx
    imul eax, SIZEOF ACTIVITY_RECORD
    lea esi, g_MemActivities
    add esi, eax

    INVOKE FormatDateKeyStr, (ACTIVITY_RECORD PTR [esi]).dateKey, ADDR dtBuf
    INVOKE FormatDurationStr, (ACTIVITY_RECORD PTR [esi]).activeDurationSec, ADDR durBuf
    movzx eax, (ACTIVITY_RECORD PTR [esi]).startHour
    mov hr, eax
    movzx eax, (ACTIVITY_RECORD PTR [esi]).startMinute
    mov mn, eax

    INVOKE wsprintf, ADDR lineBuf, ADDR szFmtTimelinePrefix, ADDR dtBuf, hr, mn, ADDR durBuf
    INVOKE SafeStrCat, ADDR lineBuf, ADDR (ACTIVITY_RECORD PTR [esi]).appName, 500
    INVOKE SafeStrCat, ADDR lineBuf, ADDR szDashSep, 500
    INVOKE SafeStrCat, ADDR lineBuf, ADDR (ACTIVITY_RECORD PTR [esi]).windowTitle, 500
    INVOKE UiCardTextLine, ADDR lineBuf, CLR_WHITE

    inc shown
    cmp recIdx, 0
    je  @finishTlCard
    dec recIdx
    jmp @appRowLp

@hdrTab2:

    INVOKE UiDrawTopRibbon, ADDR szTlRibbonTitle, ADDR szTlTab2Right
    INVOKE UiCardTop, ADDR szTlCardFiles
    INVOKE UiCardTextLine, ADDR szTlTabsBar2, CLR_ACCENT
    INVOKE UiCardDivider

    mov eax, g_MemFileEventCount
    mov totalRows, eax
    test eax, eax
    jnz @drawFilesList
    INVOKE UiCardTextLine, ADDR szTlEmptyFiles, CLR_WARN
    jmp @finishTlCard

@drawFilesList:
    mov shown, 0
    mov eax, g_MemFileEventCount
    dec eax
    cmp scrollOff, eax
    jbe @sc2Ok
    mov scrollOff, eax
@sc2Ok:
    sub eax, scrollOff
    mov recIdx, eax

@fileRowLp:
    cmp shown, 14
    jae @finishTlCard
    mov eax, recIdx
    imul eax, SIZEOF FILE_EVENT_RECORD
    lea esi, g_MemFileEvents
    add esi, eax

    INVOKE FormatDateKeyStr, (FILE_EVENT_RECORD PTR [esi]).dateKey, ADDR dtBuf
    movzx eax, (FILE_EVENT_RECORD PTR [esi]).hour
    mov hr, eax
    movzx eax, (FILE_EVENT_RECORD PTR [esi]).minute
    mov mn, eax
    INVOKE GetFileActionString, (FILE_EVENT_RECORD PTR [esi]).actionType
    mov ebx, eax

    INVOKE wsprintf, ADDR lineBuf, ADDR szFmtFileTlPrefix, ADDR dtBuf, hr, mn, ebx
    INVOKE SafeStrCat, ADDR lineBuf, ADDR (FILE_EVENT_RECORD PTR [esi]).fileName, 500
    INVOKE SafeStrCat, ADDR lineBuf, ADDR szDashSep, 500
    INVOKE SafeStrCat, ADDR lineBuf, ADDR (FILE_EVENT_RECORD PTR [esi]).folderPath, 500
    INVOKE UiCardTextLine, ADDR lineBuf, CLR_WHITE

    inc shown
    cmp recIdx, 0
    je  @finishTlCard
    dec recIdx
    jmp @fileRowLp

@hdrTab3:

    INVOKE UiDrawTopRibbon, ADDR szTlRibbonTitle, ADDR szTlTab3Right
    INVOKE UiCardTop, ADDR szTlCardSys
    INVOKE UiCardTextLine, ADDR szTlTabsBar3, CLR_ACCENT
    INVOKE UiCardDivider

    mov eax, g_MemSysEventCount
    mov totalRows, eax
    test eax, eax
    jnz @drawSysList
    INVOKE UiCardTextLine, ADDR szTlEmptySys, CLR_WARN
    jmp @finishTlCard

@drawSysList:
    mov shown, 0
    mov eax, g_MemSysEventCount
    dec eax
    cmp scrollOff, eax
    jbe @sc3Ok
    mov scrollOff, eax
@sc3Ok:
    sub eax, scrollOff
    mov recIdx, eax

@sysRowLp:
    cmp shown, 14
    jae @finishTlCard
    mov eax, recIdx
    imul eax, SIZEOF SYS_EVENT_RECORD
    lea esi, g_MemSysEvents
    add esi, eax

    INVOKE FormatDateKeyStr, (SYS_EVENT_RECORD PTR [esi]).dateKey, ADDR dtBuf
    movzx eax, (SYS_EVENT_RECORD PTR [esi]).hour
    mov hr, eax
    movzx eax, (SYS_EVENT_RECORD PTR [esi]).minute
    mov mn, eax
    INVOKE GetSysEventTypeLabel, (SYS_EVENT_RECORD PTR [esi]).eventType
    mov ebx, eax

    INVOKE wsprintf, ADDR lineBuf, ADDR szFmtSysTlPrefix, ADDR dtBuf, hr, mn, ebx
    INVOKE SafeStrCat, ADDR lineBuf, ADDR (SYS_EVENT_RECORD PTR [esi]).details, 500
    INVOKE UiCardTextLine, ADDR lineBuf, CLR_WHITE

    inc shown
    cmp recIdx, 0
    je  @finishTlCard
    dec recIdx
    jmp @sysRowLp

@finishTlCard:
    INVOKE UiCardBottom
    INVOKE UiDrawFooterBar, ADDR szTlFooter

    call UiWaitKeyAction
    cmp eax, VK_ESCAPE
    je  @exitTl
    cmp edx, '0'
    je  @exitTl
    cmp edx, 'R'
    je  @reloadTl
    cmp edx, '1'
    je  @goT1
    cmp edx, '2'
    je  @goT2
    cmp edx, '3'
    je  @goT3
    cmp eax, VK_LEFT
    je  @prevTab
    cmp eax, VK_RIGHT
    je  @nextTab
    cmp eax, VK_UP
    je  @scrollUp
    cmp eax, VK_DOWN
    je  @scrollDown
    jmp @renderTl

@goT1:
    mov activeTab, 1
    mov scrollOff, 0
    jmp @renderTl
@goT2:
    mov activeTab, 2
    mov scrollOff, 0
    jmp @renderTl
@goT3:
    mov activeTab, 3
    mov scrollOff, 0
    jmp @renderTl
@prevTab:
    mov scrollOff, 0
    cmp activeTab, 1
    je  @goT3
    dec activeTab
    jmp @renderTl
@nextTab:
    mov scrollOff, 0
    cmp activeTab, 3
    je  @goT1
    inc activeTab
    jmp @renderTl
@scrollUp:
    cmp scrollOff, 0
    je  @renderTl
    dec scrollOff
    jmp @renderTl
@scrollDown:
    mov eax, scrollOff
    inc eax
    cmp eax, totalRows
    jae @renderTl
    mov scrollOff, eax
    jmp @renderTl

@exitTl:
    ret
MenuActivityTimelineScreen ENDP

MenuScreenTimeReportsScreen PROC USES eax ebx ecx edx esi
    LOCAL rptTab:DWORD
    LOCAL customMinD:DWORD
    LOCAL customMaxD:DWORD
    LOCAL hasCustomD:DWORD
    LOCAL dStart:DWORD
    LOCAL dEnd:DWORD
    LOCAL stNow:SYSTEMTIME
    LOCAL curYr:DWORD
    LOCAL curMo:DWORD
    LOCAL totSec:DWORD
    LOCAL actSec:DWORD
    LOCAL idlSec:DWORD
    LOCAL sessCnt:DWORD
    LOCAL appsActSec:DWORD
    LOCAL dtStr1[16]:BYTE
    LOCAL dtStr2[16]:BYTE
    LOCAL durAct[24]:BYTE
    LOCAL durIdl[24]:BYTE
    LOCAL lineBuf[512]:BYTE
    LOCAL inputBuf[32]:BYTE
    LOCAL pTopApp:DWORD
    LOCAL sIdx:DWORD
    LOCAL mIdx:DWORD
    LOCAL pctM:DWORD

    mov rptTab, 1
    mov hasCustomD, 0

@reloadRpt:
    INVOKE ReloadAllHistoryData

@renderRpt:
    INVOKE GetLocalTime, ADDR stNow
    movzx eax, stNow.wYear
    mov curYr, eax
    movzx eax, stNow.wMonth
    mov curMo, eax

    cmp rptTab, 2
    je  @rangeWeek
    cmp rptTab, 3
    je  @rangeMonth
    cmp rptTab, 4
    je  @rangeYear
    cmp rptTab, 5
    je  @rangeAll

    cmp hasCustomD, 1
    je  @useCustRange
    INVOKE GetTodayDateKey
    mov dStart, eax
    mov dEnd, eax
    jmp @calcMetrics
@useCustRange:
    mov eax, customMinD
    mov dStart, eax
    mov eax, customMaxD
    mov dEnd, eax
    jmp @calcMetrics

@rangeWeek:
    INVOKE GetTodayDateKey
    mov dEnd, eax
    INVOKE SubtractDaysFromDateKey, dEnd, 6
    mov dStart, eax
    jmp @calcMetrics

@rangeMonth:
    INVOKE MakeDateKey, curYr, curMo, 1
    mov dStart, eax
    INVOKE MakeDateKey, curYr, curMo, 31
    mov dEnd, eax
    jmp @calcMetrics

@rangeYear:
    INVOKE MakeDateKey, curYr, 1, 1
    mov dStart, eax
    INVOKE MakeDateKey, curYr, 12, 31
    mov dEnd, eax
    jmp @calcMetrics

@rangeAll:
    mov dStart, 20000101
    mov dEnd, 20991231

@calcMetrics:
    INVOKE SumSessionsInDateRange, dStart, dEnd, ADDR totSec, ADDR actSec, ADDR idlSec, ADDR sessCnt
    INVOKE AggregateAppsInDateRange, dStart, dEnd
    mov appsActSec, eax
    cmp actSec, 0
    jne @drawRptFrame
    mov eax, appsActSec
    mov actSec, eax

@drawRptFrame:
    INVOKE UiDrawTopRibbon, ADDR szRptRibbonTitle, 0
    INVOKE UiCardTop, ADDR szRptCardOverview

    cmp rptTab, 1
    je  @pTab1
    cmp rptTab, 2
    je  @pTab2
    cmp rptTab, 3
    je  @pTab3
    cmp rptTab, 4
    je  @pTab4
    INVOKE UiCardTextLine, ADDR szRptTabs5, CLR_ACCENT
    jmp @afterRptTabs
@pTab1:
    INVOKE UiCardTextLine, ADDR szRptTabs1, CLR_ACCENT
    jmp @afterRptTabs
@pTab2:
    INVOKE UiCardTextLine, ADDR szRptTabs2, CLR_ACCENT
    jmp @afterRptTabs
@pTab3:
    INVOKE UiCardTextLine, ADDR szRptTabs3, CLR_ACCENT
    jmp @afterRptTabs
@pTab4:
    INVOKE UiCardTextLine, ADDR szRptTabs4, CLR_ACCENT

@afterRptTabs:
    INVOKE UiCardDivider

    INVOKE FormatDateKeyStr, dStart, ADDR dtStr1
    INVOKE FormatDateKeyStr, dEnd, ADDR dtStr2
    mov eax, dStart
    cmp eax, dEnd
    jne @fmtSpan
    INVOKE wsprintf, ADDR lineBuf, ADDR szFmtRptPeriod, ADDR dtStr1
    jmp @printPeriod
@fmtSpan:
    INVOKE wsprintf, ADDR lineBuf, ADDR szFmtRptRange, ADDR dtStr1, ADDR dtStr2
@printPeriod:
    INVOKE UiCardTextLine, ADDR lineBuf, CLR_DEFAULT

    INVOKE FormatDurationStr, actSec, ADDR durAct
    INVOKE FormatDurationStr, idlSec, ADDR durIdl
    INVOKE wsprintf, ADDR lineBuf, ADDR szFmtRptActiveIdle, ADDR durAct, ADDR durIdl
    INVOKE UiCardTextLine, ADDR lineBuf, CLR_OK

    mov pTopApp, OFFSET szRptNoneApp
    cmp g_AppStatCount, 0
    je  @fmtTopLine
    mov pTopApp, OFFSET g_AppStats[0].appName
@fmtTopLine:
    INVOKE wsprintf, ADDR lineBuf, ADDR szFmtRptSessionsAvg, sessCnt, pTopApp
    INVOKE UiCardTextLine, ADDR lineBuf, CLR_WHITE
    INVOKE UiCardBottom

    cmp rptTab, 4
    jne @drawAppDistCard

    INVOKE ZeroMemoryBuf, ADDR g_MonthActiveSec, SIZEOF g_MonthActiveSec
    INVOKE ZeroMemoryBuf, ADDR g_MonthIdleSec, SIZEOF g_MonthIdleSec
    INVOKE ZeroMemoryBuf, ADDR g_MonthSessCnt, SIZEOF g_MonthSessCnt

    mov sIdx, 0
    lea esi, g_MemSessions
@yrSumLp:
    mov eax, sIdx
    cmp eax, g_MemSessionCount
    jae @printYrCard
    mov eax, (SESSION_RECORD PTR [esi]).dateKey
    cmp eax, dStart
    jb  @yrNext
    cmp eax, dEnd
    ja  @yrNext
    xor edx, edx
    mov ebx, 100
    div ebx
    xor edx, edx
    div ebx
    cmp edx, 1
    jb  @yrNext
    cmp edx, 12
    ja  @yrNext
    mov eax, (SESSION_RECORD PTR [esi]).activeDurationSec
    add g_MonthActiveSec[edx * 4], eax
    mov eax, (SESSION_RECORD PTR [esi]).idleDurationSec
    add g_MonthIdleSec[edx * 4], eax
    inc g_MonthSessCnt[edx * 4]
@yrNext:
    add esi, SIZEOF SESSION_RECORD
    inc sIdx
    jmp @yrSumLp

@printYrCard:
    INVOKE UiCardTop, ADDR szRptCardYearMonths
    mov mIdx, 1
@mLp:
    cmp mIdx, 12
    ja  @closeYrCard
    mov ebx, mIdx
    cmp g_MonthSessCnt[ebx * 4], 0
    je  @nextM

    mov ebx, mIdx
    mov ecx, g_MonthActiveSec[ebx * 4]
    INVOKE FormatDurationStr, ecx, ADDR durAct
    mov ebx, mIdx
    mov ecx, g_MonthIdleSec[ebx * 4]
    INVOKE FormatDurationStr, ecx, ADDR durIdl

    mov ebx, mIdx
    mov ecx, g_MonthSessCnt[ebx * 4]
    INVOKE wsprintf, ADDR lineBuf, ADDR szFmtYearMonthPrefix, curYr, mIdx, ecx, ADDR durAct, ADDR durIdl

    INVOKE UiCardLeft
    INVOKE UiSetAttr, CLR_WHITE
    INVOKE WritePaddedString, ADDR lineBuf, 60

    mov pctM, 0
    cmp actSec, 0
    je  @mBar
    mov ebx, mIdx
    mov eax, g_MonthActiveSec[ebx * 4]
    imul eax, 100
    xor edx, edx
    div actSec
    mov pctM, eax
@mBar:
    INVOKE UiDrawBlockBar12, pctM
    mov al, ' '
    call WriteChar
    call WriteChar
    INVOKE UiCardRight

@nextM:
    inc mIdx
    jmp @mLp
@closeYrCard:
    INVOKE UiCardBottom

@drawAppDistCard:
    INVOKE UiCardTop, ADDR szRptCardApps
    INVOKE RenderCardAppStatRowsFixed, appsActSec, 9, 0
    INVOKE UiCardBottom
    INVOKE UiDrawFooterBar, ADDR szRptFooter

    call UiWaitKeyAction
    cmp eax, VK_ESCAPE
    je  @exitRpt
    cmp edx, '0'
    je  @exitRpt
    cmp edx, 'R'
    je  @reloadRpt
    cmp edx, '1'
    je  @t1
    cmp edx, '2'
    je  @t2
    cmp edx, '3'
    je  @t3
    cmp edx, '4'
    je  @t4
    cmp edx, '5'
    je  @t5
    cmp edx, 'D'
    je  @pickCustomDate
    cmp eax, VK_LEFT
    je  @rptLeft
    cmp eax, VK_RIGHT
    je  @rptRight
    jmp @renderRpt

@t1:
    mov rptTab, 1
    mov hasCustomD, 0
    jmp @renderRpt
@t2:
    mov rptTab, 2
    jmp @renderRpt
@t3:
    mov rptTab, 3
    jmp @renderRpt
@t4:
    mov rptTab, 4
    jmp @renderRpt
@t5:
    mov rptTab, 5
    jmp @renderRpt

@rptLeft:
    cmp rptTab, 1
    je  @t5
    dec rptTab
    jmp @renderRpt
@rptRight:
    cmp rptTab, 5
    je  @t1
    inc rptTab
    jmp @renderRpt

@pickCustomDate:
    call Crlf
    INVOKE UiPromptTextLine, ADDR szPromptCustomDate, ADDR inputBuf, 24
    INVOKE ParsePartialDateRange, ADDR inputBuf, ADDR customMinD, ADDR customMaxD
    test eax, eax
    jz  @renderRpt
    mov hasCustomD, 1
    mov rptTab, 1
    jmp @renderRpt

@exitRpt:
    ret
MenuScreenTimeReportsScreen ENDP

MenuSmartSearchScreen PROC USES eax ebx edx esi edi
    LOCAL queryBuf[MAX_NAME_LEN]:BYTE
    LOCAL isDateQuery:DWORD
    LOCAL dMin:DWORD
    LOCAL dMax:DWORD
    LOCAL matchSec:DWORD
    LOCAL lastDate:DWORD
    LOCAL remCnt:DWORD
    LOCAL dIdx:DWORD
    LOCAL selIdx:DWORD
    LOCAL startRow:DWORD
    LOCAL visIdx:DWORD
    LOCAL shownCnt:DWORD
    LOCAL dispPos:DWORD
    LOCAL dtBuf[16]:BYTE
    LOCAL durBuf[24]:BYTE
    LOCAL lineBuf[512]:BYTE
    LOCAL statusMsg[256]:BYTE
    LOCAL hasStatusMsg:DWORD
    LOCAL statusColor:DWORD
    LOCAL hr:DWORD
    LOCAL mn:DWORD

@startSearchPrompt:
    INVOKE ReloadAllHistoryData
    INVOKE UiDrawTopRibbon, ADDR szSrchRibbon, ADDR szSrchRight
    INVOKE UiCardTop, ADDR szSrchCardPrompt
    INVOKE UiCardTextLine, ADDR szSrchHintLine, CLR_DEFAULT
    INVOKE UiCardBottom
    call Crlf

    mov queryBuf[0], 0
    INVOKE UiPromptTextLine, ADDR szSrchInputLbl, ADDR queryBuf, (MAX_NAME_LEN - 1)
    test eax, eax
    jz  @exitSearch

    mov isDateQuery, 0
    cmp queryBuf[0], 0
    je  @populateResults
    INVOKE ParsePartialDateRange, ADDR queryBuf, ADDR dMin, ADDR dMax
    mov isDateQuery, eax

@populateResults:
    mov g_SearchHitCount, 0
    mov matchSec, 0
    mov lastDate, 0
    mov hasStatusMsg, 0

    cmp g_MemActivityCount, 0
    je  @scanFilesReverse

    mov eax, g_MemActivityCount
    mov remCnt, eax
    dec eax
    imul eax, SIZEOF ACTIVITY_RECORD
    lea esi, g_MemActivities
    add esi, eax

@actRevLp:
    cmp remCnt, 0
    je  @scanFilesReverse

    INVOKE StrStartsWithI, ADDR (ACTIVITY_RECORD PTR [esi]).windowTitle, ADDR szReworkSelfPrefix
    test eax, eax
    jnz @nextActRev

    cmp queryBuf[0], 0
    je  @actMatched

    cmp isDateQuery, 1
    jne @actTextChk
    mov eax, (ACTIVITY_RECORD PTR [esi]).dateKey
    cmp eax, dMin
    jb  @nextActRev
    cmp eax, dMax
    ja  @nextActRev
    jmp @actMatched

@actTextChk:
    INVOKE StrContainsI, ADDR (ACTIVITY_RECORD PTR [esi]).windowTitle, ADDR queryBuf
    test eax, eax
    jnz @actMatched
    INVOKE StrContainsI, ADDR (ACTIVITY_RECORD PTR [esi]).projectPath, ADDR queryBuf
    test eax, eax
    jnz @actMatched
    INVOKE StrContainsI, ADDR (ACTIVITY_RECORD PTR [esi]).appName, ADDR queryBuf
    test eax, eax
    jnz @actMatched
    INVOKE StrContainsI, ADDR (ACTIVITY_RECORD PTR [esi]).exeName, ADDR queryBuf
    test eax, eax
    jz  @nextActRev

@actMatched:
    mov eax, (ACTIVITY_RECORD PTR [esi]).activeDurationSec
    add matchSec, eax
    mov eax, (ACTIVITY_RECORD PTR [esi]).dateKey
    cmp eax, lastDate
    jbe @dedupActHit
    mov lastDate, eax

@dedupActHit:

    mov dIdx, 0
    lea edi, g_SearchHits
@dupHitLp:
    mov eax, dIdx
    cmp eax, g_SearchHitCount
    jae @storeActHit
    mov ebx, (SEARCH_HIT_ENTRY PTR [edi]).dateKey
    cmp ebx, (ACTIVITY_RECORD PTR [esi]).dateKey
    jne @nextDupHit
    INVOKE StrEqualsI, ADDR (SEARCH_HIT_ENTRY PTR [edi]).appName, ADDR (ACTIVITY_RECORD PTR [esi]).appName
    test eax, eax
    jz  @nextDupHit

    cmp (ACTIVITY_RECORD PTR [esi]).projectPath[0], 0
    je  @dupByTitle
    INVOKE StrEqualsI, ADDR (SEARCH_HIT_ENTRY PTR [edi]).projectPath, ADDR (ACTIVITY_RECORD PTR [esi]).projectPath
    test eax, eax
    jnz @mergeHitDur
    jmp @nextDupHit
@dupByTitle:
    INVOKE StrEqualsI, ADDR (SEARCH_HIT_ENTRY PTR [edi]).titleText, ADDR (ACTIVITY_RECORD PTR [esi]).windowTitle
    test eax, eax
    jnz @mergeHitDur
@nextDupHit:
    add edi, SIZEOF SEARCH_HIT_ENTRY
    inc dIdx
    jmp @dupHitLp

@mergeHitDur:
    mov eax, (ACTIVITY_RECORD PTR [esi]).activeDurationSec
    add (SEARCH_HIT_ENTRY PTR [edi]).durationSec, eax
    jmp @nextActRev

@storeActHit:
    cmp g_SearchHitCount, MAX_SEARCH_HITS
    jae @nextActRev

    mov eax, g_SearchHitCount
    imul eax, SIZEOF SEARCH_HIT_ENTRY
    lea edi, g_SearchHits
    add edi, eax

    mov (SEARCH_HIT_ENTRY PTR [edi]).hitKind, 1
    mov eax, (ACTIVITY_RECORD PTR [esi]).dateKey
    mov (SEARCH_HIT_ENTRY PTR [edi]).dateKey, eax
    mov ax, (ACTIVITY_RECORD PTR [esi]).startHour
    mov (SEARCH_HIT_ENTRY PTR [edi]).hour, ax
    mov ax, (ACTIVITY_RECORD PTR [esi]).startMinute
    mov (SEARCH_HIT_ENTRY PTR [edi]).minute, ax
    mov eax, (ACTIVITY_RECORD PTR [esi]).activeDurationSec
    mov (SEARCH_HIT_ENTRY PTR [edi]).durationSec, eax

    INVOKE SafeStrCopy, ADDR (SEARCH_HIT_ENTRY PTR [edi]).appName, ADDR (ACTIVITY_RECORD PTR [esi]).appName, MAX_NAME_LEN
    INVOKE SafeStrCopy, ADDR (SEARCH_HIT_ENTRY PTR [edi]).titleText, ADDR (ACTIVITY_RECORD PTR [esi]).windowTitle, MAX_TITLE_LEN
    INVOKE SafeStrCopy, ADDR (SEARCH_HIT_ENTRY PTR [edi]).exePath, ADDR (ACTIVITY_RECORD PTR [esi]).exePath, MAX_PATH_LEN
    INVOKE SafeStrCopy, ADDR (SEARCH_HIT_ENTRY PTR [edi]).projectPath, ADDR (ACTIVITY_RECORD PTR [esi]).projectPath, MAX_PATH_LEN
    inc g_SearchHitCount

@nextActRev:
    sub esi, SIZEOF ACTIVITY_RECORD
    dec remCnt
    jmp @actRevLp

@scanFilesReverse:
    cmp g_MemFileEventCount, 0
    je  @initHitBrowser

    mov eax, g_MemFileEventCount
    mov remCnt, eax
    dec eax
    imul eax, SIZEOF FILE_EVENT_RECORD
    lea esi, g_MemFileEvents
    add esi, eax

@flRevLp:
    cmp remCnt, 0
    je  @initHitBrowser

    cmp (FILE_EVENT_RECORD PTR [esi]).actionType, FILE_ACTION_REMOVED
    je  @nextFlRev
    cmp (FILE_EVENT_RECORD PTR [esi]).actionType, FILE_ACTION_RENAMED_OLD_NAME
    je  @nextFlRev

    cmp queryBuf[0], 0
    je  @flMatched

    cmp isDateQuery, 1
    jne @flTextChk
    mov eax, (FILE_EVENT_RECORD PTR [esi]).dateKey
    cmp eax, dMin
    jb  @nextFlRev
    cmp eax, dMax
    ja  @nextFlRev
    jmp @flMatched

@flTextChk:
    INVOKE StrContainsI, ADDR (FILE_EVENT_RECORD PTR [esi]).fullPath, ADDR queryBuf
    test eax, eax
    jz  @nextFlRev

@flMatched:
    mov eax, (FILE_EVENT_RECORD PTR [esi]).dateKey
    cmp eax, lastDate
    jbe @storeFlHit
    mov lastDate, eax

@storeFlHit:
    cmp g_SearchHitCount, MAX_SEARCH_HITS
    jae @nextFlRev

    mov eax, g_SearchHitCount
    imul eax, SIZEOF SEARCH_HIT_ENTRY
    lea edi, g_SearchHits
    add edi, eax

    mov (SEARCH_HIT_ENTRY PTR [edi]).hitKind, 2
    mov eax, (FILE_EVENT_RECORD PTR [esi]).dateKey
    mov (SEARCH_HIT_ENTRY PTR [edi]).dateKey, eax
    mov ax, (FILE_EVENT_RECORD PTR [esi]).hour
    mov (SEARCH_HIT_ENTRY PTR [edi]).hour, ax
    mov ax, (FILE_EVENT_RECORD PTR [esi]).minute
    mov (SEARCH_HIT_ENTRY PTR [edi]).minute, ax
    mov (SEARCH_HIT_ENTRY PTR [edi]).durationSec, 0
    mov (SEARCH_HIT_ENTRY PTR [edi]).appName[0], 0
    mov (SEARCH_HIT_ENTRY PTR [edi]).exePath[0], 0

    INVOKE SafeStrCopy, ADDR (SEARCH_HIT_ENTRY PTR [edi]).titleText, ADDR (FILE_EVENT_RECORD PTR [esi]).fileName, MAX_TITLE_LEN
    INVOKE SafeStrCopy, ADDR (SEARCH_HIT_ENTRY PTR [edi]).projectPath, ADDR (FILE_EVENT_RECORD PTR [esi]).fullPath, MAX_PATH_LEN
    inc g_SearchHitCount

@nextFlRev:
    sub esi, SIZEOF FILE_EVENT_RECORD
    dec remCnt
    jmp @flRevLp

@initHitBrowser:
    mov selIdx, 0
    mov startRow, 0

@renderSearchBrowser:
    mov eax, selIdx
    cmp eax, startRow
    jae @chkHitBot
    mov startRow, eax
@chkHitBot:
    mov ebx, startRow
    add ebx, 10
    cmp eax, ebx
    jbe @drawHitCards
    sub eax, 10
    mov startRow, eax

@drawHitCards:
    INVOKE UiDrawTopRibbon, ADDR szSrchRibbon, ADDR queryBuf
    INVOKE UiCardTop, ADDR szSrchCardHits

    cmp g_SearchHitCount, 0
    jne @drawHitRows
    INVOKE UiCardTextLine, ADDR szNoSearchHits, CLR_WARN
    jmp @closeHitCard

@drawHitRows:
    mov shownCnt, 0
    mov eax, startRow
    mov visIdx, eax

@hitRowLp:
    mov eax, visIdx
    cmp eax, g_SearchHitCount
    jae @closeHitCard
    cmp shownCnt, 11
    jae @closeHitCard

    imul eax, SIZEOF SEARCH_HIT_ENTRY
    lea esi, g_SearchHits
    add esi, eax

    INVOKE FormatDateKeyStr, (SEARCH_HIT_ENTRY PTR [esi]).dateKey, ADDR dtBuf
    movzx eax, (SEARCH_HIT_ENTRY PTR [esi]).hour
    mov hr, eax
    movzx eax, (SEARCH_HIT_ENTRY PTR [esi]).minute
    mov mn, eax

    cmp (SEARCH_HIT_ENTRY PTR [esi]).hitKind, 1
    jne @fmtFileHitRow

    INVOKE wsprintf, ADDR lineBuf, ADDR szFmtHitAppPrefix, ADDR dtBuf, hr, mn, \
        ADDR (SEARCH_HIT_ENTRY PTR [esi]).appName
    INVOKE SafeStrCat, ADDR lineBuf, ADDR (SEARCH_HIT_ENTRY PTR [esi]).titleText, 500
    jmp @emitHitRow

@fmtFileHitRow:
    INVOKE wsprintf, ADDR lineBuf, ADDR szFmtHitFilePrefix, ADDR dtBuf, hr, mn
    INVOKE SafeStrCat, ADDR lineBuf, ADDR (SEARCH_HIT_ENTRY PTR [esi]).titleText, 500

@emitHitRow:
    mov ebx, 0
    mov eax, visIdx
    cmp eax, selIdx
    jne @drawHitMenuRow
    mov ebx, 1
@drawHitMenuRow:
    INVOKE UiDrawMenuRow, ADDR lineBuf, ebx

    inc visIdx
    inc shownCnt
    jmp @hitRowLp

@closeHitCard:
    INVOKE UiCardBottom

    mov dispPos, 0
    cmp g_SearchHitCount, 0
    je  @drawSumCard
    mov eax, selIdx
    inc eax
    mov dispPos, eax

@drawSumCard:
    INVOKE UiCardTop, ADDR szSrchCardSummary
    cmp hasStatusMsg, 1
    je  @showLaunchStatus
    INVOKE FormatDurationStr, matchSec, ADDR durBuf
    INVOKE FormatDateKeyStr, lastDate, ADDR dtBuf
    INVOKE wsprintf, ADDR lineBuf, ADDR szFmtSrchSummary, g_SearchHitCount, dispPos, ADDR durBuf, ADDR dtBuf
    INVOKE UiCardTextLine, ADDR lineBuf, CLR_OK
    jmp @endSumCard

@showLaunchStatus:
    INVOKE UiCardTextLine, ADDR statusMsg, statusColor
    mov hasStatusMsg, 0

@endSumCard:
    INVOKE UiCardBottom
    INVOKE UiDrawFooterBar, ADDR szSrchFooter

    call UiWaitKeyAction
    cmp eax, VK_ESCAPE
    je  @exitSearch
    cmp edx, '0'
    je  @exitSearch
    cmp edx, 'S'
    je  @startSearchPrompt
    cmp eax, VK_UP
    je  @hitUp
    cmp eax, VK_DOWN
    je  @hitDown
    cmp eax, VK_PRIOR
    je  @hitPgUp
    cmp eax, VK_NEXT
    je  @hitPgDn
    cmp eax, VK_RETURN
    je  @openExactHitNow
    cmp edx, 'O'
    je  @openExactHitNow
    cmp edx, 'B'
    je  @bookmarkHit
    jmp @renderSearchBrowser

@hitUp:
    cmp selIdx, 0
    je  @renderSearchBrowser
    dec selIdx
    jmp @renderSearchBrowser

@hitDown:
    mov eax, selIdx
    inc eax
    cmp eax, g_SearchHitCount
    jae @renderSearchBrowser
    mov selIdx, eax
    jmp @renderSearchBrowser

@hitPgUp:
    cmp selIdx, 10
    jb  @hitZero
    sub selIdx, 10
    jmp @renderSearchBrowser
@hitZero:
    mov selIdx, 0
    jmp @renderSearchBrowser

@hitPgDn:
    cmp g_SearchHitCount, 0
    je  @renderSearchBrowser
    mov eax, selIdx
    add eax, 10
    cmp eax, g_SearchHitCount
    jb  @setHitPg
    mov eax, g_SearchHitCount
    dec eax
@setHitPg:
    mov selIdx, eax
    jmp @renderSearchBrowser

@openExactHitNow:
    cmp g_SearchHitCount, 0
    je  @startSearchPrompt
    mov eax, selIdx
    imul eax, SIZEOF SEARCH_HIT_ENTRY
    lea esi, g_SearchHits
    add esi, eax

    INVOKE LaunchProjectWithApp, \
        ADDR (SEARCH_HIT_ENTRY PTR [esi]).exePath, \
        ADDR (SEARCH_HIT_ENTRY PTR [esi]).projectPath
    test eax, eax
    jz  @hitLaunchFailed

    INVOKE wsprintf, ADDR statusMsg, ADDR szFmtSrchLaunchedOk, ADDR (SEARCH_HIT_ENTRY PTR [esi]).titleText
    mov statusColor, CLR_OK
    mov hasStatusMsg, 1
    jmp @renderSearchBrowser

@hitLaunchFailed:
    INVOKE SafeStrCopy, ADDR statusMsg, ADDR szSrchLaunchErr, 250
    mov statusColor, CLR_ERR
    mov hasStatusMsg, 1
    jmp @renderSearchBrowser

@bookmarkHit:
    cmp g_SearchHitCount, 0
    je  @renderSearchBrowser
    mov eax, selIdx
    imul eax, SIZEOF SEARCH_HIT_ENTRY
    lea esi, g_SearchHits
    add esi, eax
    INVOKE SaveQuickProjectShortcut, \
        ADDR (SEARCH_HIT_ENTRY PTR [esi]).titleText, \
        ADDR (SEARCH_HIT_ENTRY PTR [esi]).exePath, \
        ADDR (SEARCH_HIT_ENTRY PTR [esi]).projectPath
    jmp @renderSearchBrowser

@exitSearch:
    ret
MenuSmartSearchScreen ENDP
