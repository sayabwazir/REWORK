; REWORK - src\monitor_main.asm

OPTION CASEMAP:NONE

INCLUDE Irvine32.inc
INCLUDE win32_extra.inc
INCLUDE structures.inc
INCLUDE common.inc
INCLUDE mod_tracker.asm
INCLUDE mod_sys_events.asm
INCLUDE mod_file_watch.asm

.data
szArgBackground         BYTE "--background", 0

g_hMonitorMutex         DWORD 0
g_MonitorPid            DWORD 0
g_IsLoginAutoStart      DWORD 0

g_CurrentSessionId      DWORD 0
g_CurrSessionOffset     DWORD 0FFFFFFFFh
g_CurrSession           SESSION_RECORD <>

g_HasOpenActivity       DWORD 0
g_CurrActivityOffset    DWORD 0FFFFFFFFh
g_CurrActivity          ACTIVITY_RECORD <>

g_LiveStatus            LIVE_STATUS_RECORD <>

g_FgExePath             BYTE MAX_PATH_LEN DUP(0)
g_FgExeName             BYTE MAX_NAME_LEN DUP(0)
g_FgAppName             BYTE MAX_NAME_LEN DUP(0)
g_FgTitle               BYTE MAX_TITLE_LEN DUP(0)
g_FgCleanTitle          BYTE MAX_TITLE_LEN DUP(0)
g_FgProjectPath         BYTE MAX_PATH_LEN DUP(0)

g_PrevUptimeSec         DWORD 0
g_PrevMonState          DWORD MON_STATE_RUNNING
g_TickCounter           DWORD 0
g_CurrIdleSec           DWORD 0
g_IsCurrentlyIdle       DWORD 0

.code

BeginNewMonitoringSession PROTO

StampSessionHeartbeatFields PROC USES eax ebx
    LOCAL stNow:SYSTEMTIME
    LOCAL yr:DWORD
    LOCAL mo:DWORD
    LOCAL dy:DWORD
    LOCAL hr:DWORD
    LOCAL mn:DWORD
    LOCAL sc:DWORD

    INVOKE GetLocalTime, ADDR stNow
    movzx eax, stNow.wYear
    mov yr, eax
    mov g_CurrSession.endYear, ax
    movzx eax, stNow.wMonth
    mov mo, eax
    mov g_CurrSession.endMonth, ax
    movzx eax, stNow.wDay
    mov dy, eax
    mov g_CurrSession.endDay, ax
    movzx eax, stNow.wHour
    mov hr, eax
    mov g_CurrSession.endHour, ax
    movzx eax, stNow.wMinute
    mov mn, eax
    mov g_CurrSession.endMinute, ax
    movzx eax, stNow.wSecond
    mov sc, eax
    mov g_CurrSession.endSecond, ax

    INVOKE MakeDateKey, yr, mo, dy
    mov g_CurrSession.lastHeartbeatDate, eax

    INVOKE MakeTimeKey, hr, mn, sc
    mov g_CurrSession.lastHeartbeatTime, eax

    INVOKE GetUptimeSeconds
    mov g_CurrSession.lastUptimeSec, eax
    ret
StampSessionHeartbeatFields ENDP

FlushCurrentSessionRecord PROC
    INVOKE PathExistsCheck, ADDR szFileSessions
    test eax, eax
    jnz @updateExisting

    mov g_HasOpenActivity, 0
    mov g_CurrActivityOffset, 0FFFFFFFFh
    INVOKE BeginNewMonitoringSession
    ret

@updateExisting:
    cmp g_CurrSessionOffset, 0FFFFFFFFh
    je  @skip
    INVOKE StampSessionHeartbeatFields
    INVOKE UpdateRecordAtOffset, ADDR szFileSessions, g_CurrSessionOffset, \
        ADDR g_CurrSession, SIZEOF SESSION_RECORD
    test eax, eax
    jnz @skip

    INVOKE AppendRecordToFile, ADDR szFileSessions, ADDR g_CurrSession, SIZEOF SESSION_RECORD
    mov g_CurrSessionOffset, eax
@skip:
    ret
FlushCurrentSessionRecord ENDP

FlushCurrentActivityRecord PROC
    LOCAL stNow:SYSTEMTIME

    cmp g_HasOpenActivity, 0
    je  @done
    cmp g_CurrActivityOffset, 0FFFFFFFFh
    je  @done

    INVOKE GetLocalTime, ADDR stNow
    mov ax, stNow.wHour
    mov g_CurrActivity.endHour, ax
    mov ax, stNow.wMinute
    mov g_CurrActivity.endMinute, ax
    mov ax, stNow.wSecond
    mov g_CurrActivity.endSecond, ax

    INVOKE UpdateRecordAtOffset, ADDR szFileActivity, g_CurrActivityOffset, \
        ADDR g_CurrActivity, SIZEOF ACTIVITY_RECORD
    test eax, eax
    jnz @done

    INVOKE AppendRecordToFile, ADDR szFileActivity, ADDR g_CurrActivity, SIZEOF ACTIVITY_RECORD
    mov g_CurrActivityOffset, eax
@done:
    ret
FlushCurrentActivityRecord ENDP

CloseOpenActivitySegment PROC
    cmp g_HasOpenActivity, 0
    je  @done
    INVOKE FlushCurrentActivityRecord
    mov g_HasOpenActivity, 0
    mov g_CurrActivityOffset, 0FFFFFFFFh
@done:
    ret
CloseOpenActivitySegment ENDP

StartNewActivitySegment PROC USES eax ebx,
    initialSec:DWORD

    LOCAL stNow:SYSTEMTIME
    LOCAL yr:DWORD
    LOCAL mo:DWORD
    LOCAL dy:DWORD

    INVOKE ZeroMemoryBuf, ADDR g_CurrActivity, SIZEOF ACTIVITY_RECORD
    mov g_CurrActivity.magic, MAGIC_ACTIVITY
    mov eax, g_CurrentSessionId
    mov g_CurrActivity.sessionId, eax

    INVOKE MatchWorkspaceForActivity, ADDR g_FgExePath, ADDR g_FgExeName, ADDR g_FgTitle
    mov g_CurrActivity.workspaceId, eax

    test eax, eax
    jz  @timeStamp
    cmp g_CurrSession.workspaceId, 0
    jne @timeStamp
    mov g_CurrSession.workspaceId, eax
    INVOKE GetWorkspaceNameById, eax, ADDR g_CurrSession.sessionLabel, MAX_NAME_LEN

@timeStamp:
    INVOKE GetLocalTime, ADDR stNow
    movzx eax, stNow.wYear
    mov yr, eax
    mov g_CurrActivity.startYear, ax
    movzx eax, stNow.wMonth
    mov mo, eax
    mov g_CurrActivity.startMonth, ax
    movzx eax, stNow.wDay
    mov dy, eax
    mov g_CurrActivity.startDay, ax
    mov ax, stNow.wHour
    mov g_CurrActivity.startHour, ax
    mov g_CurrActivity.endHour, ax
    mov ax, stNow.wMinute
    mov g_CurrActivity.startMinute, ax
    mov g_CurrActivity.endMinute, ax
    mov ax, stNow.wSecond
    mov g_CurrActivity.startSecond, ax
    mov g_CurrActivity.endSecond, ax

    INVOKE MakeDateKey, yr, mo, dy
    mov g_CurrActivity.dateKey, eax

    mov eax, initialSec
    test eax, eax
    jnz @durOk
    mov eax, 1
@durOk:
    mov g_CurrActivity.activeDurationSec, eax

    INVOKE SafeStrCopy, ADDR g_CurrActivity.appName, ADDR g_FgAppName, MAX_NAME_LEN
    INVOKE SafeStrCopy, ADDR g_CurrActivity.exeName, ADDR g_FgExeName, MAX_NAME_LEN
    INVOKE SafeStrCopy, ADDR g_CurrActivity.exePath, ADDR g_FgExePath, MAX_PATH_LEN
    INVOKE SafeStrCopy, ADDR g_CurrActivity.windowTitle, ADDR g_FgCleanTitle, MAX_TITLE_LEN
    INVOKE SafeStrCopy, ADDR g_CurrActivity.projectPath, ADDR g_FgProjectPath, MAX_PATH_LEN

    INVOKE AppendRecordToFile, ADDR szFileActivity, ADDR g_CurrActivity, SIZEOF ACTIVITY_RECORD
    cmp eax, 0FFFFFFFFh
    je  @fail
    mov g_CurrActivityOffset, eax
    mov g_HasOpenActivity, 1
    inc g_CurrSession.appSwitchCount
    ret

@fail:
    mov g_HasOpenActivity, 0
    mov g_CurrActivityOffset, 0FFFFFFFFh
    ret
StartNewActivitySegment ENDP

WriteLiveStatusSnapshot PROC USES eax
    INVOKE ZeroMemoryBuf, ADDR g_LiveStatus, SIZEOF LIVE_STATUS_RECORD
    mov g_LiveStatus.magic, MAGIC_LIVESTATUS
    mov eax, g_MonitorPid
    mov g_LiveStatus.monitorPid, eax
    mov eax, g_Settings.monitoringState
    mov g_LiveStatus.monitoringState, eax
    mov eax, g_CurrentSessionId
    mov g_LiveStatus.currentSessionId, eax
    mov eax, g_IsCurrentlyIdle
    mov g_LiveStatus.isCurrentlyIdle, eax
    mov eax, g_CurrIdleSec
    mov g_LiveStatus.currentIdleSec, eax
    mov eax, g_CurrSession.activeDurationSec
    mov g_LiveStatus.sessionActiveSec, eax
    mov eax, g_CurrSession.idleDurationSec
    mov g_LiveStatus.sessionIdleSec, eax
    mov eax, g_CurrSession.lastHeartbeatDate
    mov g_LiveStatus.heartbeatDateKey, eax
    mov eax, g_CurrSession.lastHeartbeatTime
    mov g_LiveStatus.heartbeatTimeKey, eax

    cmp g_HasOpenActivity, 0
    je  @saveSnap
    mov eax, g_CurrActivity.activeDurationSec
    mov g_LiveStatus.currentAppDurationSec, eax
    INVOKE SafeStrCopy, ADDR g_LiveStatus.currentAppName, ADDR g_CurrActivity.appName, MAX_NAME_LEN
    INVOKE SafeStrCopy, ADDR g_LiveStatus.currentExeName, ADDR g_CurrActivity.exeName, MAX_NAME_LEN
    INVOKE SafeStrCopy, ADDR g_LiveStatus.currentExePath, ADDR g_CurrActivity.exePath, MAX_PATH_LEN
    INVOKE SafeStrCopy, ADDR g_LiveStatus.currentWindowTitle, ADDR g_CurrActivity.windowTitle, MAX_TITLE_LEN
    INVOKE SafeStrCopy, ADDR g_LiveStatus.currentProjectPath, ADDR g_CurrActivity.projectPath, MAX_PATH_LEN

@saveSnap:
    INVOKE AtomicWriteSingleFile, ADDR szFileLiveStatus, ADDR szFileLiveStatusTmp, \
        0, ADDR g_LiveStatus, SIZEOF LIVE_STATUS_RECORD
    ret
WriteLiveStatusSnapshot ENDP

BeginNewMonitoringSession PROC USES eax
    LOCAL stNow:SYSTEMTIME
    LOCAL yr:DWORD
    LOCAL mo:DWORD
    LOCAL dy:DWORD

    INVOKE LoadSettingsFromDisk
    mov eax, g_Settings.nextSessionId
    cmp eax, 1
    jae @idOk
    mov eax, 1
@idOk:
    mov g_CurrentSessionId, eax
    inc eax
    mov g_Settings.nextSessionId, eax
    INVOKE SaveSettingsToDisk

    INVOKE ZeroMemoryBuf, ADDR g_CurrSession, SIZEOF SESSION_RECORD
    mov g_CurrSession.magic, MAGIC_SESSION
    mov eax, g_CurrentSessionId
    mov g_CurrSession.sessionId, eax
    mov eax, g_Settings.activeWorkspaceId
    mov g_CurrSession.workspaceId, eax
    mov g_CurrSession.status, SESS_STATUS_ACTIVE

    INVOKE GetLocalTime, ADDR stNow
    movzx eax, stNow.wYear
    mov yr, eax
    mov g_CurrSession.startYear, ax
    mov g_CurrSession.endYear, ax
    movzx eax, stNow.wMonth
    mov mo, eax
    mov g_CurrSession.startMonth, ax
    mov g_CurrSession.endMonth, ax
    movzx eax, stNow.wDay
    mov dy, eax
    mov g_CurrSession.startDay, ax
    mov g_CurrSession.endDay, ax
    mov ax, stNow.wHour
    mov g_CurrSession.startHour, ax
    mov g_CurrSession.endHour, ax
    mov ax, stNow.wMinute
    mov g_CurrSession.startMinute, ax
    mov g_CurrSession.endMinute, ax
    mov ax, stNow.wSecond
    mov g_CurrSession.startSecond, ax
    mov g_CurrSession.endSecond, ax

    INVOKE MakeDateKey, yr, mo, dy
    mov g_CurrSession.dateKey, eax

    cmp g_CurrSession.workspaceId, 0
    je  @defaultLbl
    INVOKE GetWorkspaceNameById, g_CurrSession.workspaceId, ADDR g_CurrSession.sessionLabel, MAX_NAME_LEN
    test eax, eax
    jnz @stampAppend
@defaultLbl:
    INVOKE SafeStrCopy, ADDR g_CurrSession.sessionLabel, ADDR szDefaultSessionLbl, MAX_NAME_LEN

@stampAppend:
    INVOKE StampSessionHeartbeatFields
    INVOKE AppendRecordToFile, ADDR szFileSessions, ADDR g_CurrSession, SIZEOF SESSION_RECORD
    mov g_CurrSessionOffset, eax

    cmp g_IsLoginAutoStart, 1
    je  @logLogin
    INVOKE RecordSystemEvent, g_CurrentSessionId, SYSEVT_MON_STARTED, ADDR szEvtStartMsg
    ret
@logLogin:
    INVOKE RecordSystemEvent, g_CurrentSessionId, SYSEVT_LOGIN_AUTOSTART, ADDR szEvtLoginMsg
    ret
BeginNewMonitoringSession ENDP

main PROC
    LOCAL pCmdLine:DWORD
    LOCAL currUp:DWORD
    LOCAL deltaSec:DWORD
    LOCAL curDateKey:DWORD
    LOCAL stCheck:SYSTEMTIME
    LOCAL cYr:DWORD
    LOCAL cMo:DWORD
    LOCAL cDy:DWORD

    INVOKE AnchorAppDirectory
    INVOKE GetCurrentProcessId
    mov g_MonitorPid, eax

    INVOKE GetCommandLine
    mov pCmdLine, eax
    INVOKE StrContainsI, pCmdLine, ADDR szArgBackground
    mov g_IsLoginAutoStart, eax

    INVOKE CreateMutexA, 0, TRUE, ADDR szMonitorMutexName
    test eax, eax
    jz  @exitNow
    mov g_hMonitorMutex, eax
    INVOKE GetLastError
    cmp eax, ERROR_ALREADY_EXISTS
    je  @alreadyRunningExit

    INVOKE SetConsoleCtrlHandler, OFFSET MonitorCtrlHandler, TRUE

    INVOKE LoadSettingsFromDisk
    test eax, eax
    jnz @chkState
    INVOKE AutoEnsureWholeSystemConfig

@chkState:
    cmp g_IsLoginAutoStart, 1
    jne @chkStopped
    cmp g_Settings.autoStartup, 1
    jne @chkStopped
    mov g_Settings.monitoringState, MON_STATE_RUNNING
    INVOKE SaveSettingsToDisk
    jmp @recoverAndStart

@chkStopped:
    cmp g_Settings.monitoringState, MON_STATE_STOPPED
    je  @releaseAndExit

@recoverAndStart:
    INVOKE InspectAndRecoverPreviousSessions
    INVOKE RefreshTrackerWorkspaces
    INVOKE BeginNewMonitoringSession
    INVOKE InitFolderWatchers

    mov eax, g_Settings.monitoringState
    mov g_PrevMonState, eax
    INVOKE GetUptimeSeconds
    mov g_PrevUptimeSec, eax
    INVOKE WriteLiveStatusSnapshot

@monitorLoop:
    cmp g_ShutdownRequested, 0
    jne @cleanShutdown

    INVOKE Sleep, 500
    cmp g_ShutdownRequested, 0
    jne @cleanShutdown
    INVOKE Sleep, 500
    cmp g_ShutdownRequested, 0
    jne @cleanShutdown

    inc g_TickCounter

    INVOKE GetLocalTime, ADDR stCheck
    movzx eax, stCheck.wYear
    mov cYr, eax
    movzx eax, stCheck.wMonth
    mov cMo, eax
    movzx eax, stCheck.wDay
    mov cDy, eax
    INVOKE MakeDateKey, cYr, cMo, cDy
    mov curDateKey, eax
    cmp eax, g_CurrSession.dateKey
    je  @calcDelta

    INVOKE CloseOpenActivitySegment
    mov g_CurrSession.status, SESS_STATUS_CLOSED
    INVOKE FlushCurrentSessionRecord
    INVOKE BeginNewMonitoringSession

@calcDelta:
    INVOKE GetUptimeSeconds
    mov currUp, eax
    sub eax, g_PrevUptimeSec
    jnz @gotDelta
    mov eax, 1
@gotDelta:
    cmp eax, 15
    jbe @deltaBounded
    INVOKE CloseOpenActivitySegment
    mov eax, 1
@deltaBounded:
    mov deltaSec, eax
    mov eax, currUp
    mov g_PrevUptimeSec, eax

    mov eax, g_TickCounter
    and eax, 1
    jnz @afterSettingsSync
    INVOKE LoadSettingsFromDisk
    INVOKE RefreshTrackerWorkspaces
    INVOKE SyncFolderWatchersIfChanged

    cmp g_Settings.monitoringState, MON_STATE_STOPPED
    jne @chkPauseTransitions
    mov g_ShutdownEventCode, SYSEVT_MON_STOPPED
    jmp @cleanShutdown

@chkPauseTransitions:
    mov eax, g_Settings.monitoringState
    cmp eax, g_PrevMonState
    je  @afterSettingsSync

    mov g_PrevMonState, eax
    cmp eax, MON_STATE_PAUSED
    jne @resumedNow
    INVOKE CloseOpenActivitySegment
    INVOKE FlushCurrentSessionRecord
    INVOKE RecordSystemEvent, g_CurrentSessionId, SYSEVT_MON_PAUSED, ADDR szEvtPauseMsg
    jmp @afterSettingsSync

@resumedNow:
    INVOKE RecordSystemEvent, g_CurrentSessionId, SYSEVT_MON_RESUMED, ADDR szEvtResumeMsg

@afterSettingsSync:
    cmp g_Settings.monitoringState, MON_STATE_PAUSED
    je  @periodicPersistence

    mov eax, g_TickCounter
    and eax, 1
    jnz @checkIdleState
    INVOKE PollFolderWatchers, g_CurrentSessionId
    add g_CurrSession.fileEventCount, eax

@checkIdleState:
    INVOKE GetSystemIdleSeconds
    mov g_CurrIdleSec, eax
    cmp eax, g_Settings.idleThresholdSec
    jb  @userIsActive

    mov g_IsCurrentlyIdle, 1
    mov eax, deltaSec
    add g_CurrSession.idleDurationSec, eax
    add g_CurrSession.totalDurationSec, eax
    INVOKE CloseOpenActivitySegment
    jmp @periodicPersistence

@userIsActive:

    mov g_IsCurrentlyIdle, 0

    INVOKE QueryForegroundAppInfo, ADDR g_FgExePath, ADDR g_FgExeName, \
        ADDR g_FgAppName, ADDR g_FgTitle, g_Settings.recordWindowTitles
    test eax, eax
    jz  @noFgWindow

    INVOKE IsTransientOrSelfWindow, ADDR g_FgExeName, ADDR g_FgTitle
    test eax, eax
    jnz @noFgWindow

    INVOKE IsAppExcludedByPrivacy, ADDR g_FgExeName, ADDR g_FgAppName
    test eax, eax
    jz  @trackPermittedApp

    INVOKE CloseOpenActivitySegment
    mov eax, deltaSec
    add g_CurrSession.totalDurationSec, eax
    jmp @periodicPersistence

@trackPermittedApp:

    INVOKE ResolveProjectPathFromWindow, ADDR g_FgExeName, ADDR g_FgTitle, \
        ADDR g_FgProjectPath, ADDR g_FgCleanTitle

    mov eax, deltaSec
    add g_CurrSession.activeDurationSec, eax
    add g_CurrSession.totalDurationSec, eax

    cmp g_HasOpenActivity, 0
    je  @openFreshApp

    INVOKE StrEqualsI, ADDR g_FgExeName, ADDR g_CurrActivity.exeName
    test eax, eax
    jz  @switchedToNewApp

    cmp g_FgProjectPath[0], 0
    je  @sameProjectContinue

    cmp g_CurrActivity.projectPath[0], 0
    jne @compareProjectPaths

    INVOKE SafeStrCopy, ADDR g_CurrActivity.projectPath, ADDR g_FgProjectPath, MAX_PATH_LEN
    INVOKE SafeStrCopy, ADDR g_CurrActivity.windowTitle, ADDR g_FgCleanTitle, MAX_TITLE_LEN
    jmp @addDurContinue

@compareProjectPaths:
    INVOKE StrEqualsI, ADDR g_FgProjectPath, ADDR g_CurrActivity.projectPath
    test eax, eax
    jz  @switchedToNewApp
    jmp @addDurContinue

@sameProjectContinue:

    cmp g_CurrActivity.projectPath[0], 0
    jne @addDurContinue
    cmp g_Settings.recordWindowTitles, 0
    je  @addDurContinue
    cmp g_FgCleanTitle[0], 0
    je  @addDurContinue
    INVOKE SafeStrCopy, ADDR g_CurrActivity.windowTitle, ADDR g_FgCleanTitle, MAX_TITLE_LEN

@addDurContinue:
    mov eax, deltaSec
    add g_CurrActivity.activeDurationSec, eax
    jmp @periodicPersistence

@switchedToNewApp:
    INVOKE CloseOpenActivitySegment

@openFreshApp:
    INVOKE StartNewActivitySegment, deltaSec
    jmp @periodicPersistence

@noFgWindow:
    mov eax, deltaSec
    add g_CurrSession.totalDurationSec, eax

@periodicPersistence:

    mov eax, g_TickCounter
    and eax, 1
    jnz @chkHeartbeat60s
    INVOKE FlushCurrentActivityRecord
    INVOKE FlushCurrentSessionRecord
    INVOKE WriteLiveStatusSnapshot

@chkHeartbeat60s:
    mov eax, g_TickCounter
    xor edx, edx
    mov ebx, 60
    div ebx
    test edx, edx
    jnz @monitorLoop
    INVOKE RecordSystemEvent, g_CurrentSessionId, SYSEVT_HEARTBEAT, ADDR szEvtHeartbeatMsg
    INVOKE BackupHistoryFiles
    jmp @monitorLoop

@cleanShutdown:
    INVOKE CloseAllFolderWatchers
    INVOKE CloseOpenActivitySegment

    mov g_CurrSession.status, SESS_STATUS_CLOSED
    INVOKE FlushCurrentSessionRecord

    cmp g_ShutdownEventCode, SYSEVT_SHUTDOWN_SIGNAL
    je  @logOsShutdown
    INVOKE RecordSystemEvent, g_CurrentSessionId, SYSEVT_MON_STOPPED, ADDR szEvtStopMsg
    jmp @markLiveOffline
@logOsShutdown:
    INVOKE RecordSystemEvent, g_CurrentSessionId, SYSEVT_SHUTDOWN_SIGNAL, ADDR szEvtShutdownMsg

@markLiveOffline:
    mov g_MonitorPid, 0
    INVOKE WriteLiveStatusSnapshot
    INVOKE BackupHistoryFiles

@releaseAndExit:
    cmp g_hMonitorMutex, 0
    je  @exitNow
    INVOKE CloseHandle, g_hMonitorMutex
    jmp @exitNow

@alreadyRunningExit:
    INVOKE CloseHandle, g_hMonitorMutex

@exitNow:
    INVOKE ExitProcess, 0
main ENDP

END main
