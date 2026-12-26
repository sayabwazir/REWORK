; REWORK - src\mod_tracker.asm

LNK_SCAN_BUF_SIZE       = 4096

.data
szElevatedFallbackExe   BYTE "ElevatedProcess.exe", 0
szElevatedFallbackName  BYTE "System / Elevated App", 0
szUntitledWindow        BYTE "(Untitled Window)", 0
szSelfMonitorName       BYTE "rework_monitor.exe", 0
szLockAppExe            BYTE "LockApp.exe", 0

szReworkSelfPrefix      BYTE "REWORK - ", 0
szProgManagerTitle      BYTE "Program Manager", 0
szTaskSwitchingTitle    BYTE "Task Switching", 0
szExitDialogPrefix      BYTE "Exit --", 0
szSaveDialogTitle       BYTE "Save As", 0

szRecentSubDir          BYTE "\Microsoft\Windows\Recent\", 0
szLnkExtStr             BYTE ".lnk", 0
szRecentWildcard        BYTE "*.lnk", 0

g_LnkScanBuf            BYTE LNK_SCAN_BUF_SIZE DUP(0)

g_TrackerWsCache        WORKSPACE_RECORD MAX_MEM_WORKSPACES DUP(<>)
g_TrackerWsCount        DWORD 0

.code

RefreshTrackerWorkspaces PROC
    INVOKE LoadValidRecordsArray, ADDR szFileWorkspaces, ADDR g_TrackerWsCache, \
        SIZEOF WORKSPACE_RECORD, MAGIC_WORKSPACE, MAX_MEM_WORKSPACES
    mov g_TrackerWsCount, eax
    ret
RefreshTrackerWorkspaces ENDP

SanitizeSingleLineText PROC USES eax esi,
    pText:PTR BYTE

    mov esi, pText
    test esi, esi
    jz  @done
@lp:
    mov al, [esi]
    test al, al
    jz  @done
    cmp al, 32
    jae @next
    mov BYTE PTR [esi], ' '
@next:
    inc esi
    jmp @lp
@done:
    ret
SanitizeSingleLineText ENDP

GetSystemIdleSeconds PROC USES ebx edx
    LOCAL lii:LASTINPUTINFO

    mov lii.cbSize, SIZEOF LASTINPUTINFO
    mov lii.dwTime, 0

    INVOKE GetLastInputInfo, ADDR lii
    test eax, eax
    jz  @zeroIdle

    INVOKE GetTickCount
    sub eax, lii.dwTime
    xor edx, edx
    mov ebx, 1000
    div ebx
    ret

@zeroIdle:
    xor eax, eax
    ret
GetSystemIdleSeconds ENDP

IsTransientOrSelfWindow PROC USES esi,
    pExeName:PTR BYTE,
    pWindowTitle:PTR BYTE

    INVOKE StrStartsWithI, pWindowTitle, ADDR szReworkSelfPrefix
    test eax, eax
    jnz @ignoreIt

    INVOKE StrStartsWithI, pWindowTitle, ADDR szExitDialogPrefix
    test eax, eax
    jnz @ignoreIt

    INVOKE StrEqualsI, pWindowTitle, ADDR szTaskSwitchingTitle
    test eax, eax
    jnz @ignoreIt

    INVOKE StrEqualsI, pExeName, ADDR szKnownExplorerExe
    test eax, eax
    jz  @keepIt

    mov esi, pWindowTitle
    cmp BYTE PTR [esi], 0
    je  @ignoreIt
    INVOKE StrStartsWithI, pWindowTitle, ADDR szProgManagerTitle
    test eax, eax
    jnz @ignoreIt
    INVOKE StrEqualsI, pWindowTitle, ADDR szUntitledWindow
    test eax, eax
    jnz @ignoreIt

@keepIt:
    xor eax, eax
    ret

@ignoreIt:
    mov eax, 1
    ret
IsTransientOrSelfWindow ENDP

IsAppExcludedByPrivacy PROC USES ebx esi,
    pExeName:PTR BYTE,
    pFriendlyName:PTR BYTE

    LOCAL exLeft:DWORD

    INVOKE StrEqualsI, pExeName, ADDR szSelfMonitorName
    test eax, eax
    jnz @excluded

    INVOKE StrEqualsI, pExeName, ADDR szLockAppExe
    test eax, eax
    jnz @excluded

    mov eax, g_Settings.excludedAppCount
    test eax, eax
    jz  @allowed
    cmp eax, MAX_EXCLUDED_APPS
    jbe @cntOk
    mov eax, MAX_EXCLUDED_APPS
@cntOk:
    mov exLeft, eax
    lea esi, g_Settings.excludedApps

@chkLoop:
    cmp BYTE PTR [esi], 0
    je  @nextEntry
    INVOKE StrContainsI, pExeName, esi
    test eax, eax
    jnz @excluded
    INVOKE StrContainsI, pFriendlyName, esi
    test eax, eax
    jnz @excluded
@nextEntry:
    add esi, MAX_NAME_LEN
    dec exLeft
    jnz @chkLoop

@allowed:
    xor eax, eax
    ret

@excluded:
    mov eax, 1
    ret
IsAppExcludedByPrivacy ENDP

ExtractTargetFromLnkFile PROC USES ebx ecx edx esi edi,
    pLnkPath:PTR BYTE,
    pOutTarget:PTR BYTE

    LOCAL hFile:DWORD
    LOCAL bytesRead:DWORD
    LOCAL pos:DWORD
    LOCAL limitPos:DWORD
    LOCAL candBuf[MAX_PATH_LEN]:BYTE

    mov edi, pOutTarget
    mov BYTE PTR [edi], 0

    INVOKE CreateFile, pLnkPath, GENERIC_READ, \
        (FILE_SHARE_READ OR FILE_SHARE_WRITE), 0, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0
    cmp eax, INVALID_HANDLE_VALUE
    je  @notFound
    mov hFile, eax

    mov bytesRead, 0
    INVOKE ReadFile, hFile, ADDR g_LnkScanBuf, LNK_SCAN_BUF_SIZE, ADDR bytesRead, 0
    INVOKE CloseHandle, hFile

    mov eax, bytesRead
    cmp eax, 16
    jb  @notFound
    sub eax, 4
    mov limitPos, eax
    mov pos, 0

@scanLoop:
    mov eax, pos
    cmp eax, limitPos
    jae @notFound

    lea esi, g_LnkScanBuf
    add esi, eax

    cmp BYTE PTR [esi + 1], ':'
    jne @nextByte
    cmp BYTE PTR [esi + 2], '\'
    jne @nextByte

    mov al, [esi]
    call CharToUpperAL
    cmp al, 'A'
    jb  @nextByte
    cmp al, 'Z'
    ja  @nextByte

    xor ecx, ecx
@copyCand:
    cmp ecx, (MAX_PATH_LEN - 1)
    jae @endCand
    mov al, [esi + ecx]
    cmp al, 32
    jb  @endCand
    cmp al, 126
    ja  @endCand
    mov candBuf[ecx], al
    inc ecx
    jmp @copyCand

@endCand:
    mov candBuf[ecx], 0
    cmp ecx, 4
    jb  @nextByte

    INVOKE StrContainsI, ADDR candBuf, ADDR szLnkExtStr
    test eax, eax
    jnz @nextByte

    INVOKE PathExistsCheck, ADDR candBuf
    test eax, eax
    jz  @nextByte

    INVOKE SafeStrCopy, pOutTarget, ADDR candBuf, MAX_PATH_LEN
    mov eax, 1
    ret

@nextByte:
    inc pos
    jmp @scanLoop

@notFound:
    xor eax, eax
    ret
ExtractTargetFromLnkFile ENDP

LookupTokenInWindowsRecent PROC USES ebx ecx edx esi edi,
    pToken:PTR BYTE,
    pOutPath:PTR BYTE

    LOCAL recentDir[MAX_PATH_LEN]:BYTE
    LOCAL exactLnk[MAX_PATH_LEN]:BYTE
    LOCAL searchPat[MAX_PATH_LEN]:BYTE
    LOCAL bestLnk[MAX_PATH_LEN]:BYTE
    LOCAL wfd:WIN32_FIND_DATAA
    LOCAL hFind:DWORD
    LOCAL bestHi:DWORD
    LOCAL bestLo:DWORD
    LOCAL foundBest:DWORD

    mov edi, pOutPath
    mov BYTE PTR [edi], 0

    mov esi, pToken
    cmp BYTE PTR [esi], 0
    je  @fail
    INVOKE StrLenSafe, pToken
    cmp eax, 2
    jb  @fail

    INVOKE GetEnvironmentVariableA, ADDR szEnvAppData, ADDR recentDir, MAX_PATH_LEN
    test eax, eax
    jz  @fail
    INVOKE SafeStrCat, ADDR recentDir, ADDR szRecentSubDir, MAX_PATH_LEN

    INVOKE SafeStrCopy, ADDR exactLnk, ADDR recentDir, MAX_PATH_LEN
    INVOKE SafeStrCat, ADDR exactLnk, pToken, MAX_PATH_LEN
    INVOKE SafeStrCat, ADDR exactLnk, ADDR szLnkExtStr, MAX_PATH_LEN
    INVOKE PathExistsCheck, ADDR exactLnk
    test eax, eax
    jz  @scanPrefix
    INVOKE ExtractTargetFromLnkFile, ADDR exactLnk, pOutPath
    test eax, eax
    jnz @ok

@scanPrefix:

    INVOKE SafeStrCopy, ADDR searchPat, ADDR recentDir, MAX_PATH_LEN
    INVOKE SafeStrCat, ADDR searchPat, ADDR szRecentWildcard, MAX_PATH_LEN

    INVOKE FindFirstFileA, ADDR searchPat, ADDR wfd
    cmp eax, INVALID_HANDLE_VALUE
    je  @fail
    mov hFind, eax
    mov bestHi, 0
    mov bestLo, 0
    mov foundBest, 0

@enumRecent:
    test wfd.dwFileAttributes, FILE_ATTRIBUTE_DIRECTORY
    jnz @nextRecent

    INVOKE StrStartsWithI, ADDR wfd.cFileName, pToken
    test eax, eax
    jz  @nextRecent

    INVOKE StrLenSafe, pToken
    mov dl, wfd.cFileName[eax]
    cmp dl, '.'
    je  @cmpTime
    cmp dl, ' '
    je  @cmpTime
    cmp dl, '('
    jne @nextRecent

@cmpTime:
    mov eax, wfd.ftLastWriteTime.hiDateTime
    cmp eax, bestHi
    ja  @takeNewBest
    jb  @nextRecent
    mov eax, wfd.ftLastWriteTime.loDateTime
    cmp eax, bestLo
    jbe @nextRecent

@takeNewBest:
    mov eax, wfd.ftLastWriteTime.hiDateTime
    mov bestHi, eax
    mov eax, wfd.ftLastWriteTime.loDateTime
    mov bestLo, eax
    INVOKE SafeStrCopy, ADDR bestLnk, ADDR recentDir, MAX_PATH_LEN
    INVOKE SafeStrCat, ADDR bestLnk, ADDR wfd.cFileName, MAX_PATH_LEN
    mov foundBest, 1

@nextRecent:
    INVOKE FindNextFileA, hFind, ADDR wfd
    test eax, eax
    jnz @enumRecent

    INVOKE FindClose, hFind

    cmp foundBest, 1
    jne @fail
    INVOKE ExtractTargetFromLnkFile, ADDR bestLnk, pOutPath
    test eax, eax
    jnz @ok

@fail:
    xor eax, eax
    ret

@ok:
    mov eax, 1
    ret
LookupTokenInWindowsRecent ENDP

StripLeadingUnsavedMarkers PROC USES eax esi,
    pTok:PTR BYTE

    mov esi, pTok
@chkLead:
    movzx eax, BYTE PTR [esi]
    test al, al
    jz  @trimNow
    cmp al, '*'
    je  @blankIt
    cmp al, ' '
    je  @blankIt
    cmp al, 127
    ja  @blankIt
    jmp @trimNow
@blankIt:
    mov BYTE PTR [esi], ' '
    inc esi
    jmp @chkLead
@trimNow:
    INVOKE TrimWhitespace, pTok
    ret
StripLeadingUnsavedMarkers ENDP

ResolveProjectPathFromWindow PROC USES eax ebx ecx edx esi edi,
    pExeName:PTR BYTE,
    pWindowTitle:PTR BYTE,
    pOutProjectPath:PTR BYTE,
    pOutCleanTitle:PTR BYTE

    LOCAL candPath[MAX_PATH_LEN]:BYTE
    LOCAL seg1[MAX_TITLE_LEN]:BYTE
    LOCAL seg2[MAX_TITLE_LEN]:BYTE
    LOCAL titleWork[MAX_TITLE_LEN]:BYTE
    LOCAL tLen:DWORD
    LOCAL pos:DWORD
    LOCAL split1End:DWORD
    LOCAL split2Start:DWORD
    LOCAL split2End:DWORD
    LOCAL hasThreeSegs:DWORD

    mov edi, pOutProjectPath
    mov BYTE PTR [edi], 0
    INVOKE SafeStrCopy, pOutCleanTitle, pWindowTitle, MAX_TITLE_LEN

    mov esi, pWindowTitle
    cmp BYTE PTR [esi], 0
    je  @done
    cmp BYTE PTR [esi], '['
    je  @done
    cmp BYTE PTR [esi], '('
    je  @done

    INVOKE StrLenSafe, pWindowTitle
    mov tLen, eax
    cmp eax, 4
    jb  @done
    mov pos, 0

@driveScan:
    mov eax, pos
    add eax, 3
    cmp eax, tLen
    jae @method2Recent

    mov esi, pWindowTitle
    add esi, pos
    cmp BYTE PTR [esi + 1], ':'
    jne @nextDrivePos
    cmp BYTE PTR [esi + 2], '\'
    je  @chkDriveLet
    cmp BYTE PTR [esi + 2], '/'
    jne @nextDrivePos

@chkDriveLet:
    mov al, [esi]
    call CharToUpperAL
    cmp al, 'A'
    jb  @nextDrivePos
    cmp al, 'Z'
    ja  @nextDrivePos

    INVOKE SafeStrCopy, ADDR candPath, esi, MAX_PATH_LEN
    INVOKE Str_trim, ADDR candPath, '*'
    INVOKE TrimWhitespace, ADDR candPath

    INVOKE PathExistsCheck, ADDR candPath
    test eax, eax
    jnz @gotDirectPath

    INVOKE StrLenSafe, ADDR candPath
    mov ecx, eax
@revDash:
    cmp ecx, 4
    jb  @nextDrivePos
    cmp candPath[ecx - 3], ' '
    jne @decRev
    cmp candPath[ecx - 2], '-'
    jne @decRev
    cmp candPath[ecx - 1], ' '
    jne @decRev
    mov candPath[ecx - 3], 0
    INVOKE Str_trim, ADDR candPath, '*'
    INVOKE TrimWhitespace, ADDR candPath
    INVOKE PathExistsCheck, ADDR candPath
    test eax, eax
    jnz @gotDirectPath
@decRev:
    dec ecx
    jmp @revDash

@gotDirectPath:
    INVOKE SafeStrCopy, pOutProjectPath, ADDR candPath, MAX_PATH_LEN
    INVOKE ExtractFileName, ADDR candPath, pOutCleanTitle, MAX_TITLE_LEN
    ret

@nextDrivePos:
    inc pos
    jmp @driveScan

@method2Recent:
    INVOKE SafeStrCopy, ADDR titleWork, pWindowTitle, MAX_TITLE_LEN
    INVOKE StrLenSafe, ADDR titleWork
    mov tLen, eax
    mov seg1[0], 0
    mov seg2[0], 0
    mov hasThreeSegs, 0

    mov pos, 0
@findDash1:
    mov eax, pos
    add eax, 3
    cmp eax, tLen
    ja  @trySingleSeg

    lea esi, titleWork
    add esi, pos
    cmp BYTE PTR [esi], ' '
    jne @advD1
    cmp BYTE PTR [esi + 1], '-'
    jne @advD1
    cmp BYTE PTR [esi + 2], ' '
    je  @gotDash1
@advD1:
    inc pos
    jmp @findDash1

@trySingleSeg:
    INVOKE SafeStrCopy, ADDR seg1, ADDR titleWork, MAX_TITLE_LEN
    INVOKE StripLeadingUnsavedMarkers, ADDR seg1
    INVOKE LookupTokenInWindowsRecent, ADDR seg1, pOutProjectPath
    test eax, eax
    jz  @done
    INVOKE ExtractFileName, pOutProjectPath, pOutCleanTitle, MAX_TITLE_LEN
    ret

@gotDash1:
    mov eax, pos
    mov split1End, eax
    mov titleWork[eax], 0
    INVOKE SafeStrCopy, ADDR seg1, ADDR titleWork, MAX_TITLE_LEN
    INVOKE StripLeadingUnsavedMarkers, ADDR seg1

    mov eax, split1End
    add eax, 3
    mov split2Start, eax
    mov pos, eax

@findDash2:
    mov eax, pos
    add eax, 3
    cmp eax, tLen
    ja  @noSecondDash

    lea esi, titleWork
    add esi, pos
    cmp BYTE PTR [esi], ' '
    jne @advD2
    cmp BYTE PTR [esi + 1], '-'
    jne @advD2
    cmp BYTE PTR [esi + 2], ' '
    je  @gotDash2
@advD2:
    inc pos
    jmp @findDash2

@gotDash2:
    mov eax, pos
    mov titleWork[eax], 0
    lea esi, titleWork
    add esi, split2Start
    INVOKE SafeStrCopy, ADDR seg2, esi, MAX_TITLE_LEN
    INVOKE StripLeadingUnsavedMarkers, ADDR seg2
    mov hasThreeSegs, 1

@noSecondDash:

    cmp hasThreeSegs, 1
    jne @trySeg1Now
    INVOKE LookupTokenInWindowsRecent, ADDR seg2, pOutProjectPath
    test eax, eax
    jz  @trySeg1Now
    INVOKE SafeStrCopy, pOutCleanTitle, ADDR seg2, MAX_TITLE_LEN
    ret

@trySeg1Now:
    cmp seg1[0], 0
    je  @done

    INVOKE SafeStrCopy, pOutCleanTitle, ADDR seg1, MAX_TITLE_LEN
    INVOKE LookupTokenInWindowsRecent, ADDR seg1, pOutProjectPath
    test eax, eax
    jz  @done
    INVOKE ExtractFileName, pOutProjectPath, pOutCleanTitle, MAX_TITLE_LEN

@done:
    ret
ResolveProjectPathFromWindow ENDP

QueryForegroundAppInfo PROC USES ebx esi edi,
    pOutExePath:PTR BYTE,
    pOutExeName:PTR BYTE,
    pOutFriendlyName:PTR BYTE,
    pOutTitle:PTR BYTE,
    recordTitlesFlag:DWORD

    LOCAL hWnd:DWORD
    LOCAL dwPid:DWORD
    LOCAL hProc:DWORD
    LOCAL dwPathSize:DWORD

    mov edi, pOutExePath
    mov BYTE PTR [edi], 0
    mov edi, pOutExeName
    mov BYTE PTR [edi], 0
    mov edi, pOutFriendlyName
    mov BYTE PTR [edi], 0
    mov edi, pOutTitle
    mov BYTE PTR [edi], 0

    INVOKE GetForegroundWindow
    test eax, eax
    jz  @noWindow
    mov hWnd, eax

    mov dwPid, 0
    INVOKE GetWindowThreadProcessId, hWnd, ADDR dwPid
    mov eax, dwPid
    test eax, eax
    jz  @noWindow

    INVOKE OpenProcess, PROCESS_QUERY_LIMITED_INFORMATION, FALSE, dwPid
    test eax, eax
    jz  @elevatedFallback
    mov hProc, eax

    mov dwPathSize, MAX_PATH_LEN
    INVOKE QueryFullProcessImageNameA, hProc, 0, pOutExePath, ADDR dwPathSize
    push eax
    INVOKE CloseHandle, hProc
    pop eax

    test eax, eax
    jz  @elevatedFallback
    mov edi, pOutExePath
    cmp BYTE PTR [edi], 0
    je  @elevatedFallback

    INVOKE ExtractFileName, pOutExePath, pOutExeName, MAX_NAME_LEN
    INVOKE StripExeToFriendlyName, pOutExeName, pOutFriendlyName, MAX_NAME_LEN
    jmp @handleTitle

@elevatedFallback:
    INVOKE SafeStrCopy, pOutExeName, ADDR szElevatedFallbackExe, MAX_NAME_LEN
    INVOKE SafeStrCopy, pOutFriendlyName, ADDR szElevatedFallbackName, MAX_NAME_LEN

@handleTitle:
    cmp recordTitlesFlag, 0
    je  @privacyHiddenTitle

    INVOKE GetWindowTextA, hWnd, pOutTitle, MAX_TITLE_LEN
    test eax, eax
    jnz @cleanTitle
    INVOKE SafeStrCopy, pOutTitle, ADDR szUntitledWindow, MAX_TITLE_LEN
    jmp @doneOk

@cleanTitle:
    INVOKE SanitizeSingleLineText, pOutTitle
    jmp @doneOk

@privacyHiddenTitle:
    INVOKE SafeStrCopy, pOutTitle, ADDR szTitleHiddenMsg, MAX_TITLE_LEN

@doneOk:
    mov eax, dwPid
    ret

@noWindow:
    xor eax, eax
    ret
QueryForegroundAppInfo ENDP

MatchWorkspaceForFolder PROC USES ebx esi,
    pFolderPath:PTR BYTE

    LOCAL wsLeft:DWORD

    cmp g_Settings.activeWorkspaceId, 0
    je  @scanAll
    mov eax, g_Settings.activeWorkspaceId
    ret

@scanAll:
    mov eax, g_TrackerWsCount
    test eax, eax
    jz  @none
    mov wsLeft, eax
    lea esi, g_TrackerWsCache

@wsLoop:
    cmp (WORKSPACE_RECORD PTR [esi]).isActiveRecord, 1
    jne @nextWs
    lea ebx, (WORKSPACE_RECORD PTR [esi]).projectFolder
    cmp BYTE PTR [ebx], 0
    je  @nextWs

    INVOKE StrStartsWithI, pFolderPath, ebx
    test eax, eax
    jnz @matched
    INVOKE StrStartsWithI, ebx, pFolderPath
    test eax, eax
    jnz @matched

@nextWs:
    add esi, SIZEOF WORKSPACE_RECORD
    dec wsLeft
    jnz @wsLoop

@none:
    xor eax, eax
    ret
@matched:
    mov eax, (WORKSPACE_RECORD PTR [esi]).workspaceId
    ret
MatchWorkspaceForFolder ENDP

MatchWorkspaceForActivity PROC USES ebx esi edi,
    pExePath:PTR BYTE,
    pExeName:PTR BYTE,
    pWindowTitle:PTR BYTE

    LOCAL fileBase[MAX_NAME_LEN]:BYTE
    LOCAL appBase[MAX_NAME_LEN]:BYTE
    LOCAL wsLeft:DWORD
    LOCAL subLeft:DWORD

    cmp g_Settings.activeWorkspaceId, 0
    je  @autoMatch
    mov eax, g_Settings.activeWorkspaceId
    ret

@autoMatch:
    mov eax, g_TrackerWsCount
    test eax, eax
    jz  @noMatch
    mov wsLeft, eax
    lea esi, g_TrackerWsCache

@wsLoop:
    cmp (WORKSPACE_RECORD PTR [esi]).isActiveRecord, 1
    jne @nextWs

    mov edi, pWindowTitle
    cmp BYTE PTR [edi], '['
    je  @chkApps
    lea ebx, (WORKSPACE_RECORD PTR [esi]).workspaceName
    cmp BYTE PTR [ebx], 0
    je  @chkFiles
    INVOKE StrContainsI, pWindowTitle, ebx
    test eax, eax
    jnz @foundWs

@chkFiles:
    mov eax, (WORKSPACE_RECORD PTR [esi]).fileCount
    cmp eax, MAX_WS_FILES
    jbe @fcOk
    mov eax, MAX_WS_FILES
@fcOk:
    mov subLeft, eax
    lea edi, (WORKSPACE_RECORD PTR [esi]).registeredFiles
@fileLp:
    cmp subLeft, 0
    je  @chkApps
    cmp BYTE PTR [edi], 0
    je  @nextFile
    INVOKE ExtractFileName, edi, ADDR fileBase, MAX_NAME_LEN
    cmp fileBase[0], 0
    je  @nextFile
    INVOKE StrContainsI, pWindowTitle, ADDR fileBase
    test eax, eax
    jnz @foundWs
@nextFile:
    add edi, MAX_PATH_LEN
    dec subLeft
    jmp @fileLp

@chkApps:
    mov eax, (WORKSPACE_RECORD PTR [esi]).appCount
    cmp eax, MAX_WS_APPS
    jbe @acOk
    mov eax, MAX_WS_APPS
@acOk:
    mov subLeft, eax
    lea edi, (WORKSPACE_RECORD PTR [esi]).registeredApps
@appLp:
    cmp subLeft, 0
    je  @nextWs
    cmp BYTE PTR [edi], 0
    je  @nextApp
    INVOKE StrEqualsI, pExePath, edi
    test eax, eax
    jnz @foundWs
    INVOKE ExtractFileName, edi, ADDR appBase, MAX_NAME_LEN
    INVOKE StrEqualsI, pExeName, ADDR appBase
    test eax, eax
    jnz @foundWs
@nextApp:
    add edi, MAX_PATH_LEN
    dec subLeft
    jmp @appLp

@nextWs:
    add esi, SIZEOF WORKSPACE_RECORD
    dec wsLeft
    jnz @wsLoop

@noMatch:
    xor eax, eax
    ret
@foundWs:
    mov eax, (WORKSPACE_RECORD PTR [esi]).workspaceId
    ret
MatchWorkspaceForActivity ENDP

GetWorkspaceNameById PROC USES ecx esi,
    wsId:DWORD,
    pOutName:PTR BYTE,
    maxOut:DWORD

    mov eax, wsId
    test eax, eax
    jz  @notFound

    mov ecx, g_TrackerWsCount
    test ecx, ecx
    jz  @notFound
    lea esi, g_TrackerWsCache

@lp:
    cmp (WORKSPACE_RECORD PTR [esi]).isActiveRecord, 1
    jne @nxt
    mov eax, (WORKSPACE_RECORD PTR [esi]).workspaceId
    cmp eax, wsId
    je  @hit
@nxt:
    add esi, SIZEOF WORKSPACE_RECORD
    dec ecx
    jnz @lp

@notFound:
    xor eax, eax
    ret
@hit:
    INVOKE SafeStrCopy, pOutName, ADDR (WORKSPACE_RECORD PTR [esi]).workspaceName, maxOut
    mov eax, 1
    ret
GetWorkspaceNameById ENDP
