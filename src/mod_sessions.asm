; REWORK - src\mod_sessions.asm

MAX_MEM_SYSEVENTS       = 256

.data
g_MemSessions           SESSION_RECORD MAX_MEM_SESSIONS DUP(<>)
g_MemSessionCount       DWORD 0

g_MemActivities         ACTIVITY_RECORD MAX_MEM_ACTIVITIES DUP(<>)
g_MemActivityCount      DWORD 0

g_MemFileEvents         FILE_EVENT_RECORD MAX_MEM_FILEEVENTS DUP(<>)
g_MemFileEventCount     DWORD 0

g_MemSysEvents          SYS_EVENT_RECORD MAX_MEM_SYSEVENTS DUP(<>)
g_MemSysEventCount      DWORD 0

g_MemWorkspaces         WORKSPACE_RECORD MAX_MEM_WORKSPACES DUP(<>)
g_MemWorkspaceCount     DWORD 0

g_UiLiveStatus          LIVE_STATUS_RECORD <>
g_UiLiveValid           DWORD 0

g_SwapSessTmp           SESSION_RECORD <>

szFmtUintSimple         BYTE "%u", 0
szCommaSep              BYTE ", ", 0
szArrowSep              BYTE " -> ", 0

szStatusActiveStr       BYTE "LIVE", 0
szStatusClosedStr       BYTE "SAVED", 0
szStatusIntrStr         BYTE "RECOVERED", 0

szActEvtCreated         BYTE "Created ", 0
szActEvtDeleted         BYTE "Deleted ", 0
szActEvtModified        BYTE "Modified", 0
szActEvtRenOld          BYTE "Ren-From", 0
szActEvtRenNew          BYTE "Renamed ", 0

szWsTopTitle            BYTE "REWORK - SAVED PROJECTS (MY SHORTCUTS)", 0
szWsTopRight            BYTE "1-Click Project Open", 0
szWsCardList            BYTE "YOUR SAVED PROJECTS (Select with [Up/Down] & Press [Enter] to Open)", 0
szWsCardHelp            BYTE "HOW SAVED PROJECTS WORK", 0
szWsHelpLine1           BYTE "Tip 1 (Auto): In [1] Open Past Work or [2] Search, press [B] on any project!", 0
szWsHelpLine2           BYTE "Tip 2 (Manual): Press [N] below and paste any file/folder address (.pkt, folder).", 0
szWsEmptyLine           BYTE "No saved projects yet. Press [N] below (or [B] on any past project) to add one!", 0
szWsFooter              BYTE " [Up/Down] Select   [Enter] Open Project   [N] Add New Project   [D] Delete   [Esc] Back", 0

szWsCreateRibbon        BYTE "ADD NEW SAVED PROJECT SHORTCUT", 0
szWsPromptName          BYTE "  1. Project Name (e.g. Cisco Static Routing): ", 0
szWsPromptTarget        BYTE "  2. Paste Project File or Folder Path (e.g. C:\...\static routing.pkt): ", 0
szWsBookmarkPrompt      BYTE "  Save to My Projects! Enter Name (or press Enter to keep default): ", 0

g_ActiveWsIndices       DWORD MAX_MEM_WORKSPACES DUP(0)
g_ActiveWsCount         DWORD 0

.code

FindSessionIndexById PROTO, targetSessId:DWORD

LoadLiveStatusFromDisk PROC
    LOCAL hFile:DWORD
    LOCAL bytesRead:DWORD

    mov g_UiLiveValid, 0
    INVOKE CreateFile, ADDR szFileLiveStatus, GENERIC_READ, \
        (FILE_SHARE_READ OR FILE_SHARE_WRITE), 0, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0
    cmp eax, INVALID_HANDLE_VALUE
    je  @done
    mov hFile, eax

    INVOKE ReadFile, hFile, ADDR g_UiLiveStatus, SIZEOF LIVE_STATUS_RECORD, ADDR bytesRead, 0
    INVOKE CloseHandle, hFile
    mov eax, bytesRead
    cmp eax, SIZEOF LIVE_STATUS_RECORD
    jne @done
    cmp g_UiLiveStatus.magic, MAGIC_LIVESTATUS
    jne @done
    mov g_UiLiveValid, 1
@done:
    ret
LoadLiveStatusFromDisk ENDP

EnrichActivitiesAndSessions PROC USES eax ebx edx esi edi
    LOCAL aIdx:DWORD
    LOCAL actSessId:DWORD
    LOCAL cleanTtl[MAX_TITLE_LEN]:BYTE

    mov aIdx, 0
    lea esi, g_MemActivities

@actLp:
    mov eax, aIdx
    cmp eax, g_MemActivityCount
    jae @done

    cmp (ACTIVITY_RECORD PTR [esi]).exeName[0], 0
    je  @chkProjResolve
    INVOKE StripExeToFriendlyName, ADDR (ACTIVITY_RECORD PTR [esi]).exeName, \
        ADDR (ACTIVITY_RECORD PTR [esi]).appName, MAX_NAME_LEN

@chkProjResolve:
    cmp (ACTIVITY_RECORD PTR [esi]).projectPath[0], 0
    jne @chkSessionLink
    cmp (ACTIVITY_RECORD PTR [esi]).windowTitle[0], 0
    je  @chkSessionLink

    INVOKE ResolveProjectPathFromWindow, \
        ADDR (ACTIVITY_RECORD PTR [esi]).exeName, \
        ADDR (ACTIVITY_RECORD PTR [esi]).windowTitle, \
        ADDR (ACTIVITY_RECORD PTR [esi]).projectPath, \
        ADDR cleanTtl
    cmp cleanTtl[0], 0
    je  @chkSessionLink
    INVOKE SafeStrCopy, ADDR (ACTIVITY_RECORD PTR [esi]).windowTitle, ADDR cleanTtl, MAX_TITLE_LEN

@chkSessionLink:
    mov eax, (ACTIVITY_RECORD PTR [esi]).sessionId
    mov actSessId, eax
    INVOKE FindSessionIndexById, actSessId
    cmp eax, 0FFFFFFFFh
    jne @nextAct

    cmp g_MemSessionCount, MAX_MEM_SESSIONS
    jae @nextAct

    mov eax, g_MemSessionCount
    imul eax, SIZEOF SESSION_RECORD
    lea edi, g_MemSessions
    add edi, eax

    INVOKE ZeroMemoryBuf, edi, SIZEOF SESSION_RECORD
    mov (SESSION_RECORD PTR [edi]).magic, MAGIC_SESSION
    mov eax, actSessId
    mov (SESSION_RECORD PTR [edi]).sessionId, eax
    mov (SESSION_RECORD PTR [edi]).status, SESS_STATUS_CLOSED
    mov eax, (ACTIVITY_RECORD PTR [esi]).dateKey
    mov (SESSION_RECORD PTR [edi]).dateKey, eax
    mov ax, (ACTIVITY_RECORD PTR [esi]).startHour
    mov (SESSION_RECORD PTR [edi]).startHour, ax
    mov ax, (ACTIVITY_RECORD PTR [esi]).startMinute
    mov (SESSION_RECORD PTR [edi]).startMinute, ax
    mov eax, (ACTIVITY_RECORD PTR [esi]).activeDurationSec
    mov (SESSION_RECORD PTR [edi]).activeDurationSec, eax
    mov (SESSION_RECORD PTR [edi]).totalDurationSec, eax
    mov (SESSION_RECORD PTR [edi]).appSwitchCount, 1
    INVOKE SafeStrCopy, ADDR (SESSION_RECORD PTR [edi]).sessionLabel, ADDR szDefaultSessionLbl, MAX_NAME_LEN
    inc g_MemSessionCount

@nextAct:
    add esi, SIZEOF ACTIVITY_RECORD
    inc aIdx
    jmp @actLp

@done:
    ret
EnrichActivitiesAndSessions ENDP

ReloadAllHistoryData PROC
    INVOKE LoadSettingsFromDisk
    INVOKE RefreshTrackerWorkspaces

    INVOKE LoadValidRecordsArray, ADDR szFileSessions, ADDR g_MemSessions, \
        SIZEOF SESSION_RECORD, MAGIC_SESSION, MAX_MEM_SESSIONS
    mov g_MemSessionCount, eax

    INVOKE LoadValidRecordsArray, ADDR szFileActivity, ADDR g_MemActivities, \
        SIZEOF ACTIVITY_RECORD, MAGIC_ACTIVITY, MAX_MEM_ACTIVITIES
    mov g_MemActivityCount, eax

    INVOKE LoadValidRecordsArray, ADDR szFileHistory, ADDR g_MemFileEvents, \
        SIZEOF FILE_EVENT_RECORD, MAGIC_FILEEVENT, MAX_MEM_FILEEVENTS
    mov g_MemFileEventCount, eax

    INVOKE LoadValidRecordsArray, ADDR szFileSysHistory, ADDR g_MemSysEvents, \
        SIZEOF SYS_EVENT_RECORD, MAGIC_SYSEVENT, MAX_MEM_SYSEVENTS
    mov g_MemSysEventCount, eax

    INVOKE LoadValidRecordsArray, ADDR szFileWorkspaces, ADDR g_MemWorkspaces, \
        SIZEOF WORKSPACE_RECORD, MAGIC_WORKSPACE, MAX_MEM_WORKSPACES
    mov g_MemWorkspaceCount, eax

    INVOKE EnrichActivitiesAndSessions
    INVOKE LoadLiveStatusFromDisk
    ret
ReloadAllHistoryData ENDP

SaveAllWorkspacesArray PROC USES ebx
    mov eax, g_MemWorkspaceCount
    mov ebx, SIZEOF WORKSPACE_RECORD
    mul ebx
    INVOKE AtomicWriteSingleFile, ADDR szFileWorkspaces, ADDR szFileWorkspacesTmp, \
        ADDR szFileWorkspacesBak, ADDR g_MemWorkspaces, eax
    INVOKE RefreshTrackerWorkspaces
    ret
SaveAllWorkspacesArray ENDP

SortSessionsByDateDesc PROC USES eax ebx ecx edx esi edi
    LOCAL outerCnt:DWORD
    LOCAL innerCnt:DWORD

    mov eax, g_MemSessionCount
    cmp eax, 2
    jb  @done
    dec eax
    mov outerCnt, eax

@outerLp:
    cmp outerCnt, 0
    je  @done
    mov eax, outerCnt
    mov innerCnt, eax
    lea esi, g_MemSessions

@innerLp:
    cmp innerCnt, 0
    je  @nextOuter
    lea edi, [esi + SIZEOF SESSION_RECORD]

    mov eax, (SESSION_RECORD PTR [esi]).dateKey
    mov ebx, (SESSION_RECORD PTR [edi]).dateKey
    cmp eax, ebx
    ja  @noSwap
    jb  @doSwap

    mov eax, (SESSION_RECORD PTR [esi]).sessionId
    mov ebx, (SESSION_RECORD PTR [edi]).sessionId
    cmp eax, ebx
    jae @noSwap

@doSwap:
    INVOKE CopyMemoryBuf, ADDR g_SwapSessTmp, esi, SIZEOF SESSION_RECORD
    INVOKE CopyMemoryBuf, esi, edi, SIZEOF SESSION_RECORD
    INVOKE CopyMemoryBuf, edi, ADDR g_SwapSessTmp, SIZEOF SESSION_RECORD

@noSwap:
    add esi, SIZEOF SESSION_RECORD
    dec innerCnt
    jmp @innerLp

@nextOuter:
    dec outerCnt
    jmp @outerLp

@done:
    ret
SortSessionsByDateDesc ENDP

GetFileActionString PROC actCode:DWORD
    mov eax, actCode
    cmp eax, FILE_ACTION_ADDED
    je  @add
    cmp eax, FILE_ACTION_REMOVED
    je  @rem
    cmp eax, FILE_ACTION_RENAMED_OLD_NAME
    je  @rold
    cmp eax, FILE_ACTION_RENAMED_NEW_NAME
    je  @rnew
    mov eax, OFFSET szActEvtModified
    ret
@add:
    mov eax, OFFSET szActEvtCreated
    ret
@rem:
    mov eax, OFFSET szActEvtDeleted
    ret
@rold:
    mov eax, OFFSET szActEvtRenOld
    ret
@rnew:
    mov eax, OFFSET szActEvtRenNew
    ret
GetFileActionString ENDP

FindSessionIndexById PROC USES ecx edx esi,
    targetSessId:DWORD

    xor eax, eax
    mov ecx, g_MemSessionCount
    lea esi, g_MemSessions
@lp:
    cmp eax, ecx
    jae @notFound
    mov edx, (SESSION_RECORD PTR [esi]).sessionId
    cmp edx, targetSessId
    je  @found
    add esi, SIZEOF SESSION_RECORD
    inc eax
    jmp @lp
@found:
    ret
@notFound:
    mov eax, 0FFFFFFFFh
    ret
FindSessionIndexById ENDP

FindWorkspaceIndexById PROC USES ecx edx esi,
    targetWsId:DWORD

    xor eax, eax
    mov ecx, g_MemWorkspaceCount
    lea esi, g_MemWorkspaces
@lp:
    cmp eax, ecx
    jae @notFound
    cmp (WORKSPACE_RECORD PTR [esi]).isActiveRecord, 1
    jne @nxt
    mov edx, (WORKSPACE_RECORD PTR [esi]).workspaceId
    cmp edx, targetWsId
    je  @found
@nxt:
    add esi, SIZEOF WORKSPACE_RECORD
    inc eax
    jmp @lp
@found:
    ret
@notFound:
    mov eax, 0FFFFFFFFh
    ret
FindWorkspaceIndexById ENDP

AddFolderToMonitoredSettingsHelper PROC USES ebx esi edi,
    pFolder:PTR BYTE

    LOCAL fIdx:DWORD

    mov eax, pFolder
    cmp BYTE PTR [eax], 0
    je  @skip
    mov eax, g_Settings.monitoredFolderCount
    cmp eax, MAX_MONITORED_FOLDERS
    jae @skip

    lea esi, g_Settings.monitoredFolders
    mov fIdx, 0
@chkDup:
    mov eax, fIdx
    cmp eax, g_Settings.monitoredFolderCount
    jae @appendNow
    INVOKE StrEqualsI, esi, pFolder
    test eax, eax
    jnz @skip
    add esi, MAX_PATH_LEN
    inc fIdx
    jmp @chkDup

@appendNow:
    mov eax, g_Settings.monitoredFolderCount
    imul eax, MAX_PATH_LEN
    lea edi, g_Settings.monitoredFolders
    add edi, eax
    INVOKE SafeStrCopy, edi, pFolder, MAX_PATH_LEN
    inc g_Settings.monitoredFolderCount
    INVOKE SaveSettingsToDisk
@skip:
    ret
AddFolderToMonitoredSettingsHelper ENDP

SaveQuickProjectShortcut PROC USES eax edx,
    pDefaultName:PTR BYTE,
    pExePath:PTR BYTE,
    pProjectPath:PTR BYTE

    LOCAL newWs:WORKSPACE_RECORD
    LOCAL nameBuf[MAX_NAME_LEN]:BYTE
    LOCAL stNow:SYSTEMTIME
    LOCAL yr:DWORD
    LOCAL mo:DWORD
    LOCAL dy:DWORD

    call Crlf
    mov nameBuf[0], 0
    INVOKE UiPromptTextLine, ADDR szWsBookmarkPrompt, ADDR nameBuf, (MAX_NAME_LEN - 1)
    test eax, eax
    jz  @cancel

    cmp nameBuf[0], 0
    jne @haveName
    INVOKE SafeStrCopy, ADDR nameBuf, pDefaultName, MAX_NAME_LEN

@haveName:
    INVOKE ZeroMemoryBuf, ADDR newWs, SIZEOF WORKSPACE_RECORD
    mov newWs.magic, MAGIC_WORKSPACE
    mov newWs.isActiveRecord, 1
    mov eax, g_Settings.nextWorkspaceId
    cmp eax, 1
    jae @idOk
    mov eax, 1
@idOk:
    mov newWs.workspaceId, eax
    INVOKE SafeStrCopy, ADDR newWs.workspaceName, ADDR nameBuf, MAX_NAME_LEN

    INVOKE GetLocalTime, ADDR stNow
    movzx eax, stNow.wYear
    mov yr, eax
    movzx eax, stNow.wMonth
    mov mo, eax
    movzx eax, stNow.wDay
    mov dy, eax
    INVOKE MakeDateKey, yr, mo, dy
    mov newWs.createdDateKey, eax

    mov edx, pProjectPath
    test edx, edx
    jz  @chkExe
    cmp BYTE PTR [edx], 0
    je  @chkExe
    INVOKE SafeStrCopy, ADDR newWs.projectFolder, pProjectPath, MAX_PATH_LEN

@chkExe:
    mov edx, pExePath
    test edx, edx
    jz  @commitWs
    cmp BYTE PTR [edx], 0
    je  @commitWs
    INVOKE SafeStrCopy, ADDR newWs.registeredApps, pExePath, MAX_PATH_LEN
    mov newWs.appCount, 1

@commitWs:
    INVOKE AppendRecordToFile, ADDR szFileWorkspaces, ADDR newWs, SIZEOF WORKSPACE_RECORD
    inc g_Settings.nextWorkspaceId
    INVOKE SaveSettingsToDisk
    INVOKE RefreshTrackerWorkspaces

@cancel:
    ret
SaveQuickProjectShortcut ENDP

CreateNewWorkspaceVisualFlow PROC USES eax edx
    LOCAL newWs:WORKSPACE_RECORD
    LOCAL stNow:SYSTEMTIME
    LOCAL nameBuf[MAX_NAME_LEN]:BYTE
    LOCAL pathBuf[MAX_PATH_LEN]:BYTE
    LOCAL yr:DWORD
    LOCAL mo:DWORD
    LOCAL dy:DWORD

    INVOKE UiDrawTopRibbon, ADDR szWsCreateRibbon, ADDR szWsTopRight
    call Crlf

    mov nameBuf[0], 0
    INVOKE UiPromptTextLine, ADDR szWsPromptName, ADDR nameBuf, (MAX_NAME_LEN - 1)
    test eax, eax
    jz  @cancel
    cmp nameBuf[0], 0
    je  @cancel

    call Crlf
    mov pathBuf[0], 0
    INVOKE UiPromptTextLine, ADDR szWsPromptTarget, ADDR pathBuf, (MAX_PATH_LEN - 1)
    test eax, eax
    jz  @cancel
    cmp pathBuf[0], 0
    je  @cancel

    INVOKE Str_trim, ADDR pathBuf, 22h
    cmp pathBuf[0], 22h
    jne @saveManual
    mov pathBuf[0], ' '
    INVOKE TrimWhitespace, ADDR pathBuf

@saveManual:
    INVOKE ZeroMemoryBuf, ADDR newWs, SIZEOF WORKSPACE_RECORD
    mov newWs.magic, MAGIC_WORKSPACE
    mov newWs.isActiveRecord, 1

    mov eax, g_Settings.nextWorkspaceId
    cmp eax, 1
    jae @idOk
    mov eax, 1
@idOk:
    mov newWs.workspaceId, eax
    INVOKE SafeStrCopy, ADDR newWs.workspaceName, ADDR nameBuf, MAX_NAME_LEN
    INVOKE SafeStrCopy, ADDR newWs.projectFolder, ADDR pathBuf, MAX_PATH_LEN

    INVOKE GetLocalTime, ADDR stNow
    movzx eax, stNow.wYear
    mov yr, eax
    movzx eax, stNow.wMonth
    mov mo, eax
    movzx eax, stNow.wDay
    mov dy, eax
    INVOKE MakeDateKey, yr, mo, dy
    mov newWs.createdDateKey, eax

    INVOKE AppendRecordToFile, ADDR szFileWorkspaces, ADDR newWs, SIZEOF WORKSPACE_RECORD
    inc g_Settings.nextWorkspaceId
    INVOKE SaveSettingsToDisk
    INVOKE RefreshTrackerWorkspaces

@cancel:
    ret
CreateNewWorkspaceVisualFlow ENDP
