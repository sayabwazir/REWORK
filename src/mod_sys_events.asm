; REWORK - src\mod_sys_events.asm

.data
g_ShutdownRequested     DWORD 0
g_ShutdownEventCode     DWORD SYSEVT_MON_STOPPED

szEvtLoginMsg           BYTE "Background monitor auto-started after Windows login", 0
szEvtStartMsg           BYTE "Activity monitoring started", 0
szEvtPauseMsg           BYTE "Activity monitoring paused by user", 0
szEvtResumeMsg          BYTE "Activity monitoring resumed by user", 0
szEvtStopMsg            BYTE "Activity monitoring stopped cleanly", 0
szEvtShutdownMsg        BYTE "Windows logoff/shutdown signal received; closing session", 0
szEvtUnexpectedMsg      BYTE "Previous session ended without closing record (missing heartbeat)", 0
szEvtRestartMsg         BYTE "System restart/boot detected via monotonic uptime reset", 0
szEvtHeartbeatMsg       BYTE "Periodic monitoring heartbeat checkpoint", 0

.code

RecordSystemEvent PROC USES eax ebx,
    sessId:DWORD,
    evtType:DWORD,
    pDetails:PTR BYTE

    LOCAL rec:SYS_EVENT_RECORD
    LOCAL stNow:SYSTEMTIME
    LOCAL yr:DWORD
    LOCAL mo:DWORD
    LOCAL dy:DWORD

    INVOKE ZeroMemoryBuf, ADDR rec, SIZEOF SYS_EVENT_RECORD
    mov rec.magic, MAGIC_SYSEVENT
    mov eax, sessId
    mov rec.sessionId, eax
    mov eax, evtType
    mov rec.eventType, eax

    INVOKE GetLocalTime, ADDR stNow
    movzx eax, stNow.wYear
    mov yr, eax
    mov rec.year, ax
    movzx eax, stNow.wMonth
    mov mo, eax
    mov rec.month, ax
    movzx eax, stNow.wDay
    mov dy, eax
    mov rec.day, ax
    mov ax, stNow.wHour
    mov rec.hour, ax
    mov ax, stNow.wMinute
    mov rec.minute, ax
    mov ax, stNow.wSecond
    mov rec.second, ax

    INVOKE MakeDateKey, yr, mo, dy
    mov rec.dateKey, eax

    INVOKE GetUptimeSeconds
    mov rec.uptimeSec, eax

    INVOKE SafeStrCopy, ADDR rec.details, pDetails, MAX_TITLE_LEN
    INVOKE AppendRecordToFile, ADDR szFileSysHistory, ADDR rec, SIZEOF SYS_EVENT_RECORD
    ret
RecordSystemEvent ENDP

InspectAndRecoverPreviousSessions PROC USES ebx ecx edx esi
    LOCAL hFile:DWORD
    LOCAL bytesRead:DWORD
    LOCAL bytesWritten:DWORD
    LOCAL currOffset:DWORD
    LOCAL nextOffset:DWORD
    LOCAL sess:SESSION_RECORD
    LOCAL lastSeenUptime:DWORD
    LOCAL currUptime:DWORD
    LOCAL tmpVal:DWORD

    mov lastSeenUptime, 0
    mov currOffset, 0

    INVOKE CreateFile, ADDR szFileSessions, (GENERIC_READ OR GENERIC_WRITE), \
        (FILE_SHARE_READ OR FILE_SHARE_WRITE), 0, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0
    cmp eax, INVALID_HANDLE_VALUE
    je  @done
    mov hFile, eax

@scanLoop:
    INVOKE SetFilePointer, hFile, currOffset, 0, FILE_BEGIN
    cmp eax, 0FFFFFFFFh
    je  @closeCheckRestart

    INVOKE ReadFile, hFile, ADDR sess, SIZEOF SESSION_RECORD, ADDR bytesRead, 0
    test eax, eax
    jz  @closeCheckRestart
    mov eax, bytesRead
    cmp eax, SIZEOF SESSION_RECORD
    jb  @closeCheckRestart

    mov eax, currOffset
    add eax, SIZEOF SESSION_RECORD
    mov nextOffset, eax

    cmp sess.magic, MAGIC_SESSION
    jne @advanceNext

    mov eax, sess.lastUptimeSec
    test eax, eax
    jz  @chkStatus
    mov lastSeenUptime, eax

@chkStatus:
    cmp sess.status, SESS_STATUS_ACTIVE
    jne @advanceNext

    mov sess.status, SESS_STATUS_INTERRUPTED

    mov eax, sess.lastHeartbeatDate
    test eax, eax
    jz  @writeRecovered

    xor edx, edx
    mov ebx, 10000
    div ebx
    mov sess.endYear, ax
    mov eax, edx
    xor edx, edx
    mov ebx, 100
    div ebx
    mov sess.endMonth, ax
    mov sess.endDay, dx

    mov eax, sess.lastHeartbeatTime
    xor edx, edx
    mov ebx, 10000
    div ebx
    mov sess.endHour, ax
    mov eax, edx
    xor edx, edx
    mov ebx, 100
    div ebx
    mov sess.endMinute, ax
    mov sess.endSecond, dx

@writeRecovered:
    INVOKE SetFilePointer, hFile, currOffset, 0, FILE_BEGIN
    cmp eax, 0FFFFFFFFh
    je  @logInterrupted
    INVOKE WriteFile, hFile, ADDR sess, SIZEOF SESSION_RECORD, ADDR bytesWritten, 0
    INVOKE FlushFileBuffers, hFile

@logInterrupted:
    INVOKE RecordSystemEvent, sess.sessionId, SYSEVT_UNEXPECTED_TERM, ADDR szEvtUnexpectedMsg

@advanceNext:
    mov eax, nextOffset
    mov currOffset, eax
    jmp @scanLoop

@closeCheckRestart:
    INVOKE CloseHandle, hFile

    mov eax, lastSeenUptime
    test eax, eax
    jz  @done
    INVOKE GetUptimeSeconds
    mov currUptime, eax
    cmp eax, lastSeenUptime
    jae @done

    INVOKE RecordSystemEvent, 0, SYSEVT_RESTART_DETECTED, ADDR szEvtRestartMsg

@done:
    ret
InspectAndRecoverPreviousSessions ENDP

MonitorCtrlHandler PROC dwCtrlType:DWORD
    mov eax, dwCtrlType
    cmp eax, CTRL_SHUTDOWN_EVENT
    je  @isOsShutdown
    cmp eax, CTRL_LOGOFF_EVENT
    je  @isOsShutdown

    mov g_ShutdownEventCode, SYSEVT_MON_STOPPED
    mov g_ShutdownRequested, 1
    INVOKE Sleep, 650
    mov eax, TRUE
    ret

@isOsShutdown:
    mov g_ShutdownEventCode, SYSEVT_SHUTDOWN_SIGNAL
    mov g_ShutdownRequested, 1
    INVOKE Sleep, 800
    mov eax, TRUE
    ret
MonitorCtrlHandler ENDP
