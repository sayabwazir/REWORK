; REWORK - include\common.inc

.data

szDirData               BYTE "data", 0
szDirBackup             BYTE "data\backup", 0

szFileSettings          BYTE "data\settings.dat", 0
szFileSettingsTmp       BYTE "data\settings.tmp", 0
szFileSettingsBak       BYTE "data\backup\settings.bak", 0

szFileSessions          BYTE "data\sessions.dat", 0
szFileSessionsTmp       BYTE "data\sessions.tmp", 0
szFileSessionsBak       BYTE "data\backup\sessions.bak", 0

szFileActivity          BYTE "data\activity.dat", 0
szFileActivityTmp       BYTE "data\activity.tmp", 0
szFileActivityBak       BYTE "data\backup\activity.bak", 0

szFileSysHistory        BYTE "data\system_history.dat", 0
szFileSysHistoryTmp     BYTE "data\system_history.tmp", 0
szFileSysHistoryBak     BYTE "data\backup\system_history.bak", 0

szFileHistory           BYTE "data\file_history.dat", 0
szFileHistoryTmp        BYTE "data\file_history.tmp", 0
szFileHistoryBak        BYTE "data\backup\file_history.bak", 0

szFileWorkspaces        BYTE "data\workspaces.dat", 0
szFileWorkspacesTmp     BYTE "data\workspaces.tmp", 0
szFileWorkspacesBak     BYTE "data\backup\workspaces.bak", 0

szFileLiveStatus        BYTE "data\live_status.dat", 0
szFileLiveStatusTmp     BYTE "data\live_status.tmp", 0

szMonitorMutexName      BYTE "Local\REWORK_Monitor_Singleton_v1", 0
szMonitorExeRel         BYTE "rework_monitor.exe", 0
szEnvAppData            BYTE "APPDATA", 0
szStartupSubpath        BYTE "\Microsoft\Windows\Start Menu\Programs\Startup\REWORK_AutoStart.cmd", 0

szDefaultSessionLbl     BYTE "General Work Session", 0
szTitleHiddenMsg        BYTE "[Window Title Disabled]", 0
szShellVerbOpen         BYTE "open", 0
szEmptyStr              BYTE 0

g_AppDir                BYTE MAX_PATH_LEN DUP(0)
g_SelfExePath           BYTE MAX_PATH_LEN DUP(0)
g_MonitorFullExePath    BYTE MAX_PATH_LEN DUP(0)

g_Settings              SETTINGS_RECORD <>

.code

ZeroMemoryBuf PROC USES eax ecx edi,
    pBuf:PTR BYTE,
    byteCount:DWORD

    mov edi, pBuf
    test edi, edi
    jz  @done
    mov ecx, byteCount
    test ecx, ecx
    jz  @done
    xor eax, eax
    cld
    rep stosb
@done:
    ret
ZeroMemoryBuf ENDP

CopyMemoryBuf PROC USES ecx esi edi,
    pDst:PTR BYTE,
    pSrc:PTR BYTE,
    byteCount:DWORD

    mov edi, pDst
    mov esi, pSrc
    mov ecx, byteCount
    test ecx, ecx
    jz  @done
    cld
    rep movsb
@done:
    ret
CopyMemoryBuf ENDP

SafeStrCopy PROC USES ebx ecx esi edi,
    pDst:PTR BYTE,
    pSrc:PTR BYTE,
    maxChars:DWORD

    mov edi, pDst
    mov esi, pSrc
    mov ecx, maxChars
    xor ebx, ebx
    test edi, edi
    jz  @exit
    test ecx, ecx
    jz  @exit
    dec ecx
    test esi, esi
    jz  @terminate

@loop:
    test ecx, ecx
    jz  @terminate
    mov al, [esi]
    test al, al
    jz  @terminate
    mov [edi], al
    inc esi
    inc edi
    inc ebx
    dec ecx
    jmp @loop

@terminate:
    mov BYTE PTR [edi], 0
@exit:
    mov eax, ebx
    ret
SafeStrCopy ENDP

SafeStrCat PROC USES ebx ecx esi edi,
    pDst:PTR BYTE,
    pAppend:PTR BYTE,
    maxTotalChars:DWORD

    mov edi, pDst
    mov ecx, maxTotalChars
    test edi, edi
    jz  @done
    test ecx, ecx
    jz  @done
    dec ecx

@findEnd:
    test ecx, ecx
    jz  @nullOut
    cmp BYTE PTR [edi], 0
    je  @copyPart
    inc edi
    dec ecx
    jmp @findEnd

@copyPart:
    mov esi, pAppend
    test esi, esi
    jz  @nullOut
@catLoop:
    test ecx, ecx
    jz  @nullOut
    mov al, [esi]
    test al, al
    jz  @nullOut
    mov [edi], al
    inc esi
    inc edi
    dec ecx
    jmp @catLoop

@nullOut:
    mov BYTE PTR [edi], 0
@done:
    ret
SafeStrCat ENDP

StrLenSafe PROC USES esi,
    pStr:PTR BYTE

    xor eax, eax
    mov esi, pStr
    test esi, esi
    jz  @done
@lp:
    cmp BYTE PTR [esi + eax], 0
    je  @done
    inc eax
    jmp @lp
@done:
    ret
StrLenSafe ENDP

TrimWhitespace PROC USES eax ecx esi edi,
    pStr:PTR BYTE

    mov esi, pStr
    test esi, esi
    jz  @done

@skipLead:
    mov al, [esi]
    cmp al, ' '
    je  @nextLead
    cmp al, 9
    je  @nextLead
    jmp @shifted
@nextLead:
    inc esi
    jmp @skipLead

@shifted:
    mov edi, pStr
    cmp esi, edi
    je  @trimTail
@shiftLoop:
    mov al, [esi]
    mov [edi], al
    inc esi
    inc edi
    test al, al
    jnz @shiftLoop

@trimTail:
    INVOKE StrLenSafe, pStr
    mov ecx, eax
    mov edi, pStr
@tailLoop:
    test ecx, ecx
    jz  @done
    mov al, [edi + ecx - 1]
    cmp al, ' '
    je  @cutChar
    cmp al, 9
    je  @cutChar
    cmp al, 13
    je  @cutChar
    cmp al, 10
    je  @cutChar
    jmp @done
@cutChar:
    mov BYTE PTR [edi + ecx - 1], 0
    dec ecx
    jmp @tailLoop

@done:
    ret
TrimWhitespace ENDP

CharToUpperAL PROC
    cmp al, 'a'
    jb  @ok
    cmp al, 'z'
    ja  @ok
    sub al, 32
@ok:
    ret
CharToUpperAL ENDP

StrEqualsI PROC USES ebx esi edi,
    pStr1:PTR BYTE,
    pStr2:PTR BYTE

    mov esi, pStr1
    mov edi, pStr2
    test esi, esi
    jz  @notEq
    test edi, edi
    jz  @notEq

@lp:
    mov al, [esi]
    call CharToUpperAL
    mov bl, al

    mov al, [edi]
    call CharToUpperAL

    cmp bl, al
    jne @notEq
    test al, al
    jz  @isEq
    inc esi
    inc edi
    jmp @lp

@isEq:
    mov eax, 1
    ret
@notEq:
    xor eax, eax
    ret
StrEqualsI ENDP

StrStartsWithI PROC USES ebx esi edi,
    pFull:PTR BYTE,
    pPrefix:PTR BYTE

    mov esi, pFull
    mov edi, pPrefix
    test esi, esi
    jz  @no
    test edi, edi
    jz  @no
    cmp BYTE PTR [edi], 0
    je  @no

@lp:
    mov al, [edi]
    test al, al
    jz  @yes

    cmp al, '/'
    jne @n1
    mov al, '\'
@n1:
    call CharToUpperAL
    mov bl, al

    mov al, [esi]
    test al, al
    jz  @no
    cmp al, '/'
    jne @n2
    mov al, '\'
@n2:
    call CharToUpperAL

    cmp bl, al
    jne @no
    inc esi
    inc edi
    jmp @lp

@yes:
    mov eax, 1
    ret
@no:
    xor eax, eax
    ret
StrStartsWithI ENDP

StrContainsI PROC USES ebx ecx edx esi edi,
    pHaystack:PTR BYTE,
    pNeedle:PTR BYTE

    mov esi, pHaystack
    mov edi, pNeedle
    test esi, esi
    jz  @notFound
    test edi, edi
    jz  @notFound
    cmp BYTE PTR [edi], 0
    je  @found

@outerLoop:
    cmp BYTE PTR [esi], 0
    je  @notFound

    mov ecx, esi
    mov edx, edi

@innerLoop:
    mov al, [edx]
    test al, al
    jz  @found
    call CharToUpperAL
    mov bl, al

    mov al, [ecx]
    test al, al
    jz  @notFound
    call CharToUpperAL

    cmp al, bl
    jne @advanceOuter
    inc ecx
    inc edx
    jmp @innerLoop

@advanceOuter:
    inc esi
    jmp @outerLoop

@found:
    mov eax, 1
    ret
@notFound:
    xor eax, eax
    ret
StrContainsI ENDP

ExtractFileName PROC USES eax esi edi,
    pFullPath:PTR BYTE,
    pOutName:PTR BYTE,
    maxOut:DWORD

    mov esi, pFullPath
    mov edi, esi
    test esi, esi
    jz  @empty

@scan:
    mov al, [esi]
    test al, al
    jz  @copyNow
    cmp al, '\'
    je  @markNext
    cmp al, '/'
    je  @markNext
    inc esi
    jmp @scan

@markNext:
    inc esi
    mov edi, esi
    jmp @scan

@copyNow:
    INVOKE SafeStrCopy, pOutName, edi, maxOut
    ret

@empty:
    mov edi, pOutName
    mov BYTE PTR [edi], 0
    ret
ExtractFileName ENDP

.data
szKnownVsExe            BYTE "devenv.exe", 0
szKnownVsName           BYTE "Visual Studio", 0
szKnownCodeExe          BYTE "Code.exe", 0
szKnownCodeName         BYTE "VS Code", 0
szKnownChromeExe        BYTE "chrome.exe", 0
szKnownChromeName       BYTE "Google Chrome", 0
szKnownEdgeExe          BYTE "msedge.exe", 0
szKnownEdgeName         BYTE "Microsoft Edge", 0
szKnownWordExe          BYTE "WINWORD.EXE", 0
szKnownWordName         BYTE "Microsoft Word", 0
szKnownExcelExe         BYTE "EXCEL.EXE", 0
szKnownExcelName        BYTE "Microsoft Excel", 0
szKnownPptExe           BYTE "POWERPNT.EXE", 0
szKnownPptName          BYTE "PowerPoint", 0
szKnownExplorerExe      BYTE "explorer.exe", 0
szKnownExplorerName     BYTE "File Explorer", 0
szKnownNotepadExe       BYTE "notepad.exe", 0
szKnownNotepadName      BYTE "Notepad", 0
szKnownCmdExe           BYTE "cmd.exe", 0
szKnownCmdName          BYTE "Command Prompt", 0
szKnownPwshExe          BYTE "powershell.exe", 0
szKnownPwshName         BYTE "PowerShell", 0
szKnownWTExe            BYTE "WindowsTerminal.exe", 0
szKnownWTName           BYTE "Windows Terminal", 0
szKnownPtExe            BYTE "PacketTracer.exe", 0
szKnownPtName           BYTE "Cisco Packet Tracer", 0
szKnownFfExe            BYTE "firefox.exe", 0
szKnownFfName           BYTE "Mozilla Firefox", 0
szKnownAgyExe           BYTE "Antigravity.exe", 0
szKnownAgyName          BYTE "Antigravity", 0

.code
StripExeToFriendlyName PROC USES eax ecx esi edi,
    pExeName:PTR BYTE,
    pOutFriendly:PTR BYTE,
    maxOut:DWORD

    INVOKE StrEqualsI, pExeName, ADDR szKnownVsExe
    test eax, eax
    jnz @isVs
    INVOKE StrEqualsI, pExeName, ADDR szKnownCodeExe
    test eax, eax
    jnz @isCode
    INVOKE StrEqualsI, pExeName, ADDR szKnownChromeExe
    test eax, eax
    jnz @isChrome
    INVOKE StrEqualsI, pExeName, ADDR szKnownEdgeExe
    test eax, eax
    jnz @isEdge
    INVOKE StrEqualsI, pExeName, ADDR szKnownWordExe
    test eax, eax
    jnz @isWord
    INVOKE StrEqualsI, pExeName, ADDR szKnownExcelExe
    test eax, eax
    jnz @isExcel
    INVOKE StrEqualsI, pExeName, ADDR szKnownPptExe
    test eax, eax
    jnz @isPpt
    INVOKE StrEqualsI, pExeName, ADDR szKnownExplorerExe
    test eax, eax
    jnz @isExplorer
    INVOKE StrEqualsI, pExeName, ADDR szKnownNotepadExe
    test eax, eax
    jnz @isNotepad
    INVOKE StrEqualsI, pExeName, ADDR szKnownCmdExe
    test eax, eax
    jnz @isCmd
    INVOKE StrEqualsI, pExeName, ADDR szKnownPwshExe
    test eax, eax
    jnz @isPwsh
    INVOKE StrEqualsI, pExeName, ADDR szKnownWTExe
    test eax, eax
    jnz @isWT
    INVOKE StrEqualsI, pExeName, ADDR szKnownPtExe
    test eax, eax
    jnz @isPt
    INVOKE StrEqualsI, pExeName, ADDR szKnownFfExe
    test eax, eax
    jnz @isFf
    INVOKE StrEqualsI, pExeName, ADDR szKnownAgyExe
    test eax, eax
    jnz @isAgy

    INVOKE SafeStrCopy, pOutFriendly, pExeName, maxOut
    INVOKE StrLenSafe, pOutFriendly
    cmp eax, 4
    jbe @capFirst
    mov edi, pOutFriendly
    add edi, eax
    sub edi, 4
    cmp BYTE PTR [edi], '.'
    jne @capFirst
    mov BYTE PTR [edi], 0

@capFirst:
    mov edi, pOutFriendly
    mov al, [edi]
    call CharToUpperAL
    mov [edi], al
    ret

@isVs:
    INVOKE SafeStrCopy, pOutFriendly, ADDR szKnownVsName, maxOut
    ret
@isCode:
    INVOKE SafeStrCopy, pOutFriendly, ADDR szKnownCodeName, maxOut
    ret
@isChrome:
    INVOKE SafeStrCopy, pOutFriendly, ADDR szKnownChromeName, maxOut
    ret
@isEdge:
    INVOKE SafeStrCopy, pOutFriendly, ADDR szKnownEdgeName, maxOut
    ret
@isWord:
    INVOKE SafeStrCopy, pOutFriendly, ADDR szKnownWordName, maxOut
    ret
@isExcel:
    INVOKE SafeStrCopy, pOutFriendly, ADDR szKnownExcelName, maxOut
    ret
@isPpt:
    INVOKE SafeStrCopy, pOutFriendly, ADDR szKnownPptName, maxOut
    ret
@isExplorer:
    INVOKE SafeStrCopy, pOutFriendly, ADDR szKnownExplorerName, maxOut
    ret
@isNotepad:
    INVOKE SafeStrCopy, pOutFriendly, ADDR szKnownNotepadName, maxOut
    ret
@isCmd:
    INVOKE SafeStrCopy, pOutFriendly, ADDR szKnownCmdName, maxOut
    ret
@isPwsh:
    INVOKE SafeStrCopy, pOutFriendly, ADDR szKnownPwshName, maxOut
    ret
@isWT:
    INVOKE SafeStrCopy, pOutFriendly, ADDR szKnownWTName, maxOut
    ret
@isPt:
    INVOKE SafeStrCopy, pOutFriendly, ADDR szKnownPtName, maxOut
    ret
@isFf:
    INVOKE SafeStrCopy, pOutFriendly, ADDR szKnownFfName, maxOut
    ret
@isAgy:
    INVOKE SafeStrCopy, pOutFriendly, ADDR szKnownAgyName, maxOut
    ret
StripExeToFriendlyName ENDP

PathExistsCheck PROTO, pPath:PTR BYTE

LaunchProjectWithApp PROC USES ebx esi edi,
    pExePath:PTR BYTE,
    pProjectPath:PTR BYTE

    LOCAL quotedParam[300]:BYTE
    LOCAL exeBase[MAX_NAME_LEN]:BYTE

    mov esi, pProjectPath
    test esi, esi
    jz  @launchExeOnly
    cmp BYTE PTR [esi], 0
    je  @launchExeOnly

    INVOKE PathExistsCheck, pProjectPath
    test eax, eax
    jz  @failLaunch

    mov edi, pExePath
    test edi, edi
    jz  @openTargetDirect
    cmp BYTE PTR [edi], 0
    je  @openTargetDirect

    INVOKE ExtractFileName, pExePath, ADDR exeBase, MAX_NAME_LEN
    INVOKE StrEqualsI, ADDR exeBase, ADDR szKnownExplorerExe
    test eax, eax
    jnz @openTargetDirect

    INVOKE PathExistsCheck, pExePath
    test eax, eax
    jz  @openTargetDirect

    mov quotedParam[0], 22h
    mov quotedParam[1], 0
    INVOKE SafeStrCat, ADDR quotedParam, pProjectPath, 295
    INVOKE StrLenSafe, ADDR quotedParam
    mov quotedParam[eax], 22h
    mov quotedParam[eax + 1], 0

    INVOKE ShellExecuteA, 0, ADDR szShellVerbOpen, pExePath, ADDR quotedParam, 0, SW_SHOWNORMAL
    cmp eax, 32
    jbe @openTargetDirect
    mov eax, 1
    ret

@openTargetDirect:

    INVOKE ShellExecuteA, 0, ADDR szShellVerbOpen, pProjectPath, 0, 0, SW_SHOWNORMAL
    cmp eax, 32
    jbe @failLaunch
    mov eax, 1
    ret

@launchExeOnly:
    mov edi, pExePath
    test edi, edi
    jz  @failLaunch
    cmp BYTE PTR [edi], 0
    je  @failLaunch
    INVOKE PathExistsCheck, pExePath
    test eax, eax
    jz  @failLaunch
    INVOKE ShellExecuteA, 0, ADDR szShellVerbOpen, pExePath, 0, 0, SW_SHOWNORMAL
    cmp eax, 32
    jbe @failLaunch
    mov eax, 1
    ret

@failLaunch:
    xor eax, eax
    ret
LaunchProjectWithApp ENDP

MakeDateKey PROC USES ebx edx,
    wYear:DWORD,
    wMonth:DWORD,
    wDay:DWORD

    mov eax, wYear
    cmp eax, 2000
    jae @yrOk
    mov eax, 2000
@yrOk:
    mov ebx, 10000
    mul ebx
    mov ebx, eax

    mov eax, wMonth
    cmp eax, 1
    jae @m1
    mov eax, 1
@m1:
    cmp eax, 12
    jbe @m2
    mov eax, 12
@m2:
    imul eax, 100
    add ebx, eax

    mov eax, wDay
    cmp eax, 1
    jae @d1
    mov eax, 1
@d1:
    cmp eax, 31
    jbe @d2
    mov eax, 31
@d2:
    add eax, ebx
    ret
MakeDateKey ENDP

MakeTimeKey PROC USES ebx,
    wHour:DWORD,
    wMin:DWORD,
    wSec:DWORD

    mov eax, wHour
    imul eax, 10000
    mov ebx, wMin
    imul ebx, 100
    add eax, ebx
    add eax, wSec
    ret
MakeTimeKey ENDP

ParseDateStringYYYYMMDD PROC USES ebx ecx edx esi,
    pStr:PTR BYTE

    LOCAL yr:DWORD
    LOCAL mo:DWORD
    LOCAL dy:DWORD

    mov esi, pStr
    test esi, esi
    jz  @bad

    xor ebx, ebx
    mov ecx, 4
@yrLp:
    movzx eax, BYTE PTR [esi]
    cmp al, '0'
    jb  @bad
    cmp al, '9'
    ja  @bad
    sub eax, '0'
    imul ebx, 10
    add ebx, eax
    inc esi
    loop @yrLp
    mov yr, ebx

    cmp BYTE PTR [esi], '-'
    je  @skipSep1
    cmp BYTE PTR [esi], '/'
    jne @moStart
@skipSep1:
    inc esi

@moStart:
    xor ebx, ebx
    mov ecx, 2
@moLp:
    movzx eax, BYTE PTR [esi]
    cmp al, '0'
    jb  @bad
    cmp al, '9'
    ja  @bad
    sub eax, '0'
    imul ebx, 10
    add ebx, eax
    inc esi
    loop @moLp
    mov mo, ebx

    cmp BYTE PTR [esi], '-'
    je  @skipSep2
    cmp BYTE PTR [esi], '/'
    jne @dyStart
@skipSep2:
    inc esi

@dyStart:
    xor ebx, ebx
    mov ecx, 2
@dyLp:
    movzx eax, BYTE PTR [esi]
    cmp al, '0'
    jb  @bad
    cmp al, '9'
    ja  @bad
    sub eax, '0'
    imul ebx, 10
    add ebx, eax
    inc esi
    loop @dyLp
    mov dy, ebx

    cmp yr, 2000
    jb  @bad
    cmp yr, 2099
    ja  @bad
    cmp mo, 1
    jb  @bad
    cmp mo, 12
    ja  @bad
    cmp dy, 1
    jb  @bad
    cmp dy, 31
    ja  @bad

    INVOKE MakeDateKey, yr, mo, dy
    ret

@bad:
    xor eax, eax
    ret
ParseDateStringYYYYMMDD ENDP

DaysInMonthHelper PROC USES ebx edx,
    yr:DWORD,
    mo:DWORD

    mov eax, mo
    cmp eax, 2
    je  @feb
    cmp eax, 4
    je  @d30
    cmp eax, 6
    je  @d30
    cmp eax, 9
    je  @d30
    cmp eax, 11
    je  @d30
    mov eax, 31
    ret
@d30:
    mov eax, 30
    ret
@feb:
    mov eax, yr
    xor edx, edx
    mov ebx, 400
    div ebx
    test edx, edx
    jz  @d29
    mov eax, yr
    xor edx, edx
    mov ebx, 100
    div ebx
    test edx, edx
    jz  @d28
    mov eax, yr
    and eax, 3
    jz  @d29
@d28:
    mov eax, 28
    ret
@d29:
    mov eax, 29
    ret
DaysInMonthHelper ENDP

SubtractDaysFromDateKey PROC USES ebx ecx edx,
    dateKey:DWORD,
    daysBack:DWORD

    LOCAL yr:DWORD
    LOCAL mo:DWORD
    LOCAL dy:DWORD

    mov eax, dateKey
    xor edx, edx
    mov ebx, 10000
    div ebx
    mov yr, eax

    mov eax, edx
    xor edx, edx
    mov ebx, 100
    div ebx
    mov mo, eax
    mov dy, edx

    mov ecx, daysBack
@subLoop:
    test ecx, ecx
    jz  @done
    dec dy
    cmp dy, 1
    jae @nextIter

    dec mo
    cmp mo, 1
    jae @gotMo
    mov mo, 12
    dec yr
@gotMo:
    INVOKE DaysInMonthHelper, yr, mo
    mov dy, eax
@nextIter:
    dec ecx
    jmp @subLoop

@done:
    INVOKE MakeDateKey, yr, mo, dy
    ret
SubtractDaysFromDateKey ENDP

GetUptimeSeconds PROC USES ebx edx
    INVOKE GetTickCount64

    cmp edx, 999
    jb  @doDiv
    mov edx, 999
@doDiv:
    mov ebx, 1000
    div ebx
    ret
GetUptimeSeconds ENDP

.data
szFmtDateKey            BYTE "%04u-%02u-%02u", 0
szFmtTimeHMS            BYTE "%02u:%02u:%02u", 0
szFmtDurHMS             BYTE "%uh %02um %02us", 0
szFmtDurMS              BYTE "%um %02us", 0

.code

FormatDateKeyStr PROC USES eax ebx edx,
    dateKey:DWORD,
    pOutBuf:PTR BYTE

    LOCAL yr:DWORD
    LOCAL mo:DWORD
    LOCAL dy:DWORD

    mov eax, dateKey
    test eax, eax
    jnz @valid
    mov edx, pOutBuf
    mov BYTE PTR [edx], '-'
    mov BYTE PTR [edx+1], 0
    ret
@valid:
    xor edx, edx
    mov ebx, 10000
    div ebx
    mov yr, eax
    mov eax, edx
    xor edx, edx
    mov ebx, 100
    div ebx
    mov mo, eax
    mov dy, edx

    INVOKE wsprintf, pOutBuf, ADDR szFmtDateKey, yr, mo, dy
    ret
FormatDateKeyStr ENDP

FormatTimeStr PROC USES eax,
    wHour:DWORD,
    wMin:DWORD,
    wSec:DWORD,
    pOutBuf:PTR BYTE

    INVOKE wsprintf, pOutBuf, ADDR szFmtTimeHMS, wHour, wMin, wSec
    ret
FormatTimeStr ENDP

FormatDurationStr PROC USES eax ebx edx,
    totalSec:DWORD,
    pOutBuf:PTR BYTE

    LOCAL hrs:DWORD
    LOCAL mins:DWORD
    LOCAL secs:DWORD

    mov eax, totalSec
    xor edx, edx
    mov ebx, 3600
    div ebx
    mov hrs, eax

    mov eax, edx
    xor edx, edx
    mov ebx, 60
    div ebx
    mov mins, eax
    mov secs, edx

    cmp hrs, 0
    je  @shortFmt
    INVOKE wsprintf, pOutBuf, ADDR szFmtDurHMS, hrs, mins, secs
    ret
@shortFmt:
    INVOKE wsprintf, pOutBuf, ADDR szFmtDurMS, mins, secs
    ret
FormatDurationStr ENDP

WritePaddedString PROC USES eax ebx ecx esi,
    pStr:PTR BYTE,
    colWidth:DWORD

    mov esi, pStr
    mov ecx, colWidth
    xor ebx, ebx
@lp:
    test ecx, ecx
    jz  @done
    cmp ebx, 1
    je  @padSpace
    mov al, [esi]
    test al, al
    jz  @switchPad
    cmp ecx, 1
    jne @emitChar

    cmp BYTE PTR [esi + 1], 0
    je  @emitChar
    mov al, '.'
@emitChar:
    call WriteChar
    inc esi
    dec ecx
    jmp @lp

@switchPad:
    mov ebx, 1
@padSpace:
    mov al, ' '
    call WriteChar
    dec ecx
    jmp @lp

@done:
    ret
WritePaddedString ENDP

PathExistsCheck PROC USES ebx,
    pPath:PTR BYTE

    mov eax, pPath
    test eax, eax
    jz  @missing
    cmp BYTE PTR [eax], 0
    je  @missing

    INVOKE GetFileAttributesA, pPath
    cmp eax, INVALID_FILE_ATTRIBUTES
    je  @missing
    mov eax, 1
    ret
@missing:
    xor eax, eax
    ret
PathExistsCheck ENDP

IsDirectoryPath PROC,
    pPath:PTR BYTE

    mov eax, pPath
    test eax, eax
    jz  @no
    cmp BYTE PTR [eax], 0
    je  @no

    INVOKE GetFileAttributesA, pPath
    cmp eax, INVALID_FILE_ATTRIBUTES
    je  @no
    test eax, FILE_ATTRIBUTE_DIRECTORY
    jz  @no
    mov eax, 1
    ret
@no:
    xor eax, eax
    ret
IsDirectoryPath ENDP

AnchorAppDirectory PROC USES eax ecx esi edi
    INVOKE GetModuleFileNameA, 0, ADDR g_SelfExePath, MAX_PATH_LEN
    test eax, eax
    jz  @makeDirs

    INVOKE SafeStrCopy, ADDR g_AppDir, ADDR g_SelfExePath, MAX_PATH_LEN

    INVOKE StrLenSafe, ADDR g_AppDir
    mov ecx, eax
    lea edi, g_AppDir
@revScan:
    test ecx, ecx
    jz  @makeDirs
    mov al, [edi + ecx - 1]
    cmp al, '\'
    je  @cutHere
    cmp al, '/'
    je  @cutHere
    dec ecx
    jmp @revScan

@cutHere:
    mov BYTE PTR [edi + ecx - 1], 0
    INVOKE SetCurrentDirectoryA, ADDR g_AppDir

    INVOKE SafeStrCopy, ADDR g_MonitorFullExePath, ADDR g_AppDir, MAX_PATH_LEN
    INVOKE StrLenSafe, ADDR g_MonitorFullExePath
    lea edi, g_MonitorFullExePath
    mov BYTE PTR [edi + eax], '\'
    mov BYTE PTR [edi + eax + 1], 0
    INVOKE SafeStrCat, ADDR g_MonitorFullExePath, ADDR szMonitorExeRel, MAX_PATH_LEN

@makeDirs:
    INVOKE CreateDirectoryA, ADDR szDirData, 0
    INVOKE CreateDirectoryA, ADDR szDirBackup, 0
    ret
AnchorAppDirectory ENDP

IsMonitorRunningLive PROC
    INVOKE OpenMutexA, SYNCHRONIZE_ACCESS, FALSE, ADDR szMonitorMutexName
    test eax, eax
    jz  @notRunning
    INVOKE CloseHandle, eax
    mov eax, 1
    ret
@notRunning:
    xor eax, eax
    ret
IsMonitorRunningLive ENDP

AppendRecordToFile PROC USES ebx,
    pFilePath:PTR BYTE,
    pRecord:PTR BYTE,
    recordSize:DWORD

    LOCAL hFile:DWORD
    LOCAL bytesWritten:DWORD
    LOCAL recOffset:DWORD

    INVOKE CreateFile, pFilePath, (GENERIC_READ OR GENERIC_WRITE), \
        (FILE_SHARE_READ OR FILE_SHARE_WRITE), 0, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0
    cmp eax, INVALID_HANDLE_VALUE
    je  @fail
    mov hFile, eax

    INVOKE SetFilePointer, hFile, 0, 0, FILE_END
    cmp eax, 0FFFFFFFFh
    je  @closeFail
    mov recOffset, eax

    INVOKE WriteFile, hFile, pRecord, recordSize, ADDR bytesWritten, 0
    test eax, eax
    jz  @closeFail
    mov eax, bytesWritten
    cmp eax, recordSize
    jne @closeFail

    INVOKE FlushFileBuffers, hFile
    INVOKE CloseHandle, hFile
    mov eax, recOffset
    ret

@closeFail:
    INVOKE CloseHandle, hFile
@fail:
    mov eax, 0FFFFFFFFh
    ret
AppendRecordToFile ENDP

UpdateRecordAtOffset PROC,
    pFilePath:PTR BYTE,
    byteOffset:DWORD,
    pRecord:PTR BYTE,
    recordSize:DWORD

    LOCAL hFile:DWORD
    LOCAL bytesWritten:DWORD

    cmp byteOffset, 0FFFFFFFFh
    je  @fail

    INVOKE CreateFile, pFilePath, (GENERIC_READ OR GENERIC_WRITE), \
        (FILE_SHARE_READ OR FILE_SHARE_WRITE), 0, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0
    cmp eax, INVALID_HANDLE_VALUE
    je  @fail
    mov hFile, eax

    INVOKE SetFilePointer, hFile, byteOffset, 0, FILE_BEGIN
    cmp eax, 0FFFFFFFFh
    je  @closeFail

    INVOKE WriteFile, hFile, pRecord, recordSize, ADDR bytesWritten, 0
    test eax, eax
    jz  @closeFail
    mov eax, bytesWritten
    cmp eax, recordSize
    jne @closeFail

    INVOKE FlushFileBuffers, hFile
    INVOKE CloseHandle, hFile
    mov eax, 1
    ret

@closeFail:
    INVOKE CloseHandle, hFile
@fail:
    xor eax, eax
    ret
UpdateRecordAtOffset ENDP

AtomicWriteSingleFile PROC,
    pTargetPath:PTR BYTE,
    pTmpPath:PTR BYTE,
    pBakPath:PTR BYTE,
    pData:PTR BYTE,
    dataSize:DWORD

    LOCAL hTmp:DWORD
    LOCAL bytesWritten:DWORD

    INVOKE CreateFile, pTmpPath, GENERIC_WRITE, FILE_SHARE_READ, 0, \
        CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0
    cmp eax, INVALID_HANDLE_VALUE
    je  @fail
    mov hTmp, eax

    INVOKE WriteFile, hTmp, pData, dataSize, ADDR bytesWritten, 0
    test eax, eax
    jz  @closeFail
    mov eax, bytesWritten
    cmp eax, dataSize
    jne @closeFail

    INVOKE FlushFileBuffers, hTmp
    INVOKE CloseHandle, hTmp

    mov eax, pBakPath
    test eax, eax
    jz  @doMove
    INVOKE PathExistsCheck, pTargetPath
    test eax, eax
    jz  @doMove
    INVOKE CopyFileA, pTargetPath, pBakPath, FALSE

@doMove:
    INVOKE MoveFileExA, pTmpPath, pTargetPath, (MOVEFILE_REPLACE_EXISTING OR MOVEFILE_WRITE_THROUGH)
    test eax, eax
    jz  @delFail
    mov eax, 1
    ret

@closeFail:
    INVOKE CloseHandle, hTmp
@delFail:
    INVOKE DeleteFileA, pTmpPath
@fail:
    xor eax, eax
    ret
AtomicWriteSingleFile ENDP

BackupHistoryFiles PROC
    INVOKE PathExistsCheck, ADDR szFileSettings
    test eax, eax
    jz  @b1
    INVOKE CopyFileA, ADDR szFileSettings, ADDR szFileSettingsBak, FALSE
@b1:
    INVOKE PathExistsCheck, ADDR szFileSessions
    test eax, eax
    jz  @b2
    INVOKE CopyFileA, ADDR szFileSessions, ADDR szFileSessionsBak, FALSE
@b2:
    INVOKE PathExistsCheck, ADDR szFileActivity
    test eax, eax
    jz  @b3
    INVOKE CopyFileA, ADDR szFileActivity, ADDR szFileActivityBak, FALSE
@b3:
    INVOKE PathExistsCheck, ADDR szFileSysHistory
    test eax, eax
    jz  @b4
    INVOKE CopyFileA, ADDR szFileSysHistory, ADDR szFileSysHistoryBak, FALSE
@b4:
    INVOKE PathExistsCheck, ADDR szFileHistory
    test eax, eax
    jz  @b5
    INVOKE CopyFileA, ADDR szFileHistory, ADDR szFileHistoryBak, FALSE
@b5:
    INVOKE PathExistsCheck, ADDR szFileWorkspaces
    test eax, eax
    jz  @b6
    INVOKE CopyFileA, ADDR szFileWorkspaces, ADDR szFileWorkspacesBak, FALSE
@b6:
    ret
BackupHistoryFiles ENDP

InitDefaultSettings PROC
    INVOKE ZeroMemoryBuf, ADDR g_Settings, SIZEOF SETTINGS_RECORD
    mov g_Settings.magic, MAGIC_SETTINGS
    mov g_Settings.version, DATA_SCHEMA_VERSION
    mov g_Settings.isConfigured, 0
    mov g_Settings.monitoringState, MON_STATE_RUNNING
    mov g_Settings.autoStartup, 0
    mov g_Settings.recordWindowTitles, 1
    mov g_Settings.idleThresholdSec, 60
    mov g_Settings.nextSessionId, 1
    mov g_Settings.nextWorkspaceId, 1
    mov g_Settings.activeWorkspaceId, 0
    mov g_Settings.monitoredFolderCount, 0
    mov g_Settings.excludedAppCount, 0
    ret
InitDefaultSettings ENDP

ValidateSettingsBuffer PROC
    cmp g_Settings.magic, MAGIC_SETTINGS
    jne @corrupt
    cmp g_Settings.version, DATA_SCHEMA_VERSION
    jne @corrupt

    cmp g_Settings.monitoredFolderCount, MAX_MONITORED_FOLDERS
    jbe @fOk
    mov g_Settings.monitoredFolderCount, MAX_MONITORED_FOLDERS
@fOk:
    cmp g_Settings.excludedAppCount, MAX_EXCLUDED_APPS
    jbe @eOk
    mov g_Settings.excludedAppCount, MAX_EXCLUDED_APPS
@eOk:
    cmp g_Settings.idleThresholdSec, 10
    jae @iOk
    mov g_Settings.idleThresholdSec, 60
@iOk:
    cmp g_Settings.nextSessionId, 1
    jae @sOk
    mov g_Settings.nextSessionId, 1
@sOk:
    cmp g_Settings.nextWorkspaceId, 1
    jae @wOk
    mov g_Settings.nextWorkspaceId, 1
@wOk:
    mov eax, 1
    ret
@corrupt:
    xor eax, eax
    ret
ValidateSettingsBuffer ENDP

SaveSettingsToDisk PROC
    mov g_Settings.magic, MAGIC_SETTINGS
    mov g_Settings.version, DATA_SCHEMA_VERSION
    INVOKE AtomicWriteSingleFile, ADDR szFileSettings, ADDR szFileSettingsTmp, \
        ADDR szFileSettingsBak, ADDR g_Settings, SIZEOF SETTINGS_RECORD
    ret
SaveSettingsToDisk ENDP

LoadSettingsFromDisk PROC
    LOCAL hFile:DWORD
    LOCAL bytesRead:DWORD

    INVOKE CreateFile, ADDR szFileSettings, GENERIC_READ, \
        (FILE_SHARE_READ OR FILE_SHARE_WRITE), 0, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0
    cmp eax, INVALID_HANDLE_VALUE
    je  @tryBackup
    mov hFile, eax

    INVOKE ReadFile, hFile, ADDR g_Settings, SIZEOF SETTINGS_RECORD, ADDR bytesRead, 0
    INVOKE CloseHandle, hFile
    mov eax, bytesRead
    cmp eax, SIZEOF SETTINGS_RECORD
    jne @tryBackup

    INVOKE ValidateSettingsBuffer
    test eax, eax
    jz  @tryBackup
    mov eax, 1
    ret

@tryBackup:

    INVOKE CreateFile, ADDR szFileSettingsBak, GENERIC_READ, \
        (FILE_SHARE_READ OR FILE_SHARE_WRITE), 0, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0
    cmp eax, INVALID_HANDLE_VALUE
    je  @initNew
    mov hFile, eax

    INVOKE ReadFile, hFile, ADDR g_Settings, SIZEOF SETTINGS_RECORD, ADDR bytesRead, 0
    INVOKE CloseHandle, hFile
    mov eax, bytesRead
    cmp eax, SIZEOF SETTINGS_RECORD
    jne @initNew

    INVOKE ValidateSettingsBuffer
    test eax, eax
    jz  @initNew

    INVOKE SaveSettingsToDisk
    mov eax, 1
    ret

@initNew:
    INVOKE InitDefaultSettings
    xor eax, eax
    ret
LoadSettingsFromDisk ENDP

LoadValidRecordsArray PROC USES ebx ecx edx esi edi,
    pFilePath:PTR BYTE,
    pDestArray:PTR BYTE,
    recordSize:DWORD,
    expectedMagic:DWORD,
    maxRecords:DWORD

    LOCAL hFile:DWORD
    LOCAL bytesRead:DWORD
    LOCAL validCount:DWORD

    mov validCount, 0
    INVOKE CreateFile, pFilePath, GENERIC_READ, \
        (FILE_SHARE_READ OR FILE_SHARE_WRITE), 0, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0
    cmp eax, INVALID_HANDLE_VALUE
    je  @done
    mov hFile, eax

    mov edi, pDestArray

@readLoop:
    mov eax, validCount
    cmp eax, maxRecords
    jae @closeDone

    INVOKE ReadFile, hFile, edi, recordSize, ADDR bytesRead, 0
    test eax, eax
    jz  @closeDone
    mov eax, bytesRead
    cmp eax, recordSize
    jb  @closeDone

    mov eax, DWORD PTR [edi]
    cmp eax, expectedMagic
    jne @skipDamaged

    add edi, recordSize
    inc validCount
    jmp @readLoop

@skipDamaged:

    jmp @readLoop

@closeDone:
    INVOKE CloseHandle, hFile
@done:
    mov eax, validCount
    ret
LoadValidRecordsArray ENDP

GetStartupScriptPath PROC,
    pOutPath:PTR BYTE

    INVOKE GetEnvironmentVariableA, ADDR szEnvAppData, pOutPath, MAX_PATH_LEN
    test eax, eax
    jz  @fail
    cmp eax, (MAX_PATH_LEN - 80)
    jae @fail
    INVOKE SafeStrCat, pOutPath, ADDR szStartupSubpath, MAX_PATH_LEN
    mov eax, 1
    ret
@fail:
    xor eax, eax
    ret
GetStartupScriptPath ENDP

.data
szRegRunKeyPath         BYTE "Software\Microsoft\Windows\CurrentVersion\Run", 0
szRegRunValueName       BYTE "REWORK_BackgroundMonitor", 0
szQuoteStr              BYTE 22h, 0
szBgArgSuffix           BYTE 22h, " --background", 0
szEnvUserProfile        BYTE "USERPROFILE", 0
szSubDesktop            BYTE "\Desktop", 0
szSubDocuments          BYTE "\Documents", 0
szSubDownloads          BYTE "\Downloads", 0

.code
ApplyAutoStartupSetting PROC USES ebx ecx
    LOCAL startupCmdPath[MAX_PATH_LEN]:BYTE
    LOCAL regCmdBuf[512]:BYTE
    LOCAL cmdBytes:DWORD
    LOCAL hRegKey:DWORD

    INVOKE GetStartupScriptPath, ADDR startupCmdPath
    test eax, eax
    jz  @doRegistry
    INVOKE DeleteFileA, ADDR startupCmdPath

@doRegistry:
    mov hRegKey, 0
    INVOKE RegOpenKeyExA, HKEY_CURRENT_USER, ADDR szRegRunKeyPath, 0, KEY_SET_VALUE, ADDR hRegKey
    test eax, eax
    jnz @fail

    cmp g_Settings.autoStartup, 0
    je  @removeRegVal

    INVOKE SafeStrCopy, ADDR regCmdBuf, ADDR szQuoteStr, 512
    INVOKE SafeStrCat, ADDR regCmdBuf, ADDR g_MonitorFullExePath, 512
    INVOKE SafeStrCat, ADDR regCmdBuf, ADDR szBgArgSuffix, 512
    INVOKE StrLenSafe, ADDR regCmdBuf
    inc eax
    mov cmdBytes, eax

    INVOKE RegSetValueExA, hRegKey, ADDR szRegRunValueName, 0, REG_SZ, ADDR regCmdBuf, cmdBytes
    INVOKE RegCloseKey, hRegKey
    mov eax, 1
    ret

@removeRegVal:
    INVOKE RegDeleteValueA, hRegKey, ADDR szRegRunValueName
    INVOKE RegCloseKey, hRegKey
    mov eax, 1
    ret

@fail:
    xor eax, eax
    ret
ApplyAutoStartupSetting ENDP

AutoPopulateDefaultUserFolders PROC USES eax ebx ecx edi
    LOCAL userHome[MAX_PATH_LEN]:BYTE
    LOCAL candidate[MAX_PATH_LEN]:BYTE

    INVOKE GetEnvironmentVariableA, ADDR szEnvUserProfile, ADDR userHome, MAX_PATH_LEN
    test eax, eax
    jz  @done

    cmp g_Settings.monitoredFolderCount, MAX_MONITORED_FOLDERS
    jae @done
    INVOKE SafeStrCopy, ADDR candidate, ADDR userHome, MAX_PATH_LEN
    INVOKE SafeStrCat, ADDR candidate, ADDR szSubDesktop, MAX_PATH_LEN
    INVOKE IsDirectoryPath, ADDR candidate
    test eax, eax
    jz  @tryDocs
    mov eax, g_Settings.monitoredFolderCount
    imul eax, MAX_PATH_LEN
    lea edi, g_Settings.monitoredFolders
    add edi, eax
    INVOKE SafeStrCopy, edi, ADDR candidate, MAX_PATH_LEN
    inc g_Settings.monitoredFolderCount

@tryDocs:

    cmp g_Settings.monitoredFolderCount, MAX_MONITORED_FOLDERS
    jae @done
    INVOKE SafeStrCopy, ADDR candidate, ADDR userHome, MAX_PATH_LEN
    INVOKE SafeStrCat, ADDR candidate, ADDR szSubDocuments, MAX_PATH_LEN
    INVOKE IsDirectoryPath, ADDR candidate
    test eax, eax
    jz  @done
    mov eax, g_Settings.monitoredFolderCount
    imul eax, MAX_PATH_LEN
    lea edi, g_Settings.monitoredFolders
    add edi, eax
    INVOKE SafeStrCopy, edi, ADDR candidate, MAX_PATH_LEN
    inc g_Settings.monitoredFolderCount

@done:
    mov g_Settings.reservedPad[0], 1
    ret
AutoPopulateDefaultUserFolders ENDP

ParsePartialDateRange PROC USES ebx ecx edx esi,
    pStr:PTR BYTE,
    pOutMin:PTR DWORD,
    pOutMax:PTR DWORD

    LOCAL yr:DWORD
    LOCAL mo:DWORD
    LOCAL sLen:DWORD

    INVOKE StrLenSafe, pStr
    mov sLen, eax
    cmp eax, 4
    jb  @notDate

    INVOKE ParseDateStringYYYYMMDD, pStr
    test eax, eax
    jz  @tryYearOrMonth
    mov edx, pOutMin
    mov [edx], eax
    mov edx, pOutMax
    mov [edx], eax
    mov eax, 1
    ret

@tryYearOrMonth:

    mov esi, pStr
    xor ebx, ebx
    mov ecx, 4
@yrLp:
    movzx eax, BYTE PTR [esi]
    cmp al, '0'
    jb  @notDate
    cmp al, '9'
    ja  @notDate
    sub eax, '0'
    imul ebx, 10
    add ebx, eax
    inc esi
    dec ecx
    jnz @yrLp

    cmp ebx, 2000
    jb  @notDate
    cmp ebx, 2099
    ja  @notDate
    mov yr, ebx

    cmp BYTE PTR [esi], 0
    jne @chkMonthPart
    INVOKE MakeDateKey, yr, 1, 1
    mov edx, pOutMin
    mov [edx], eax
    INVOKE MakeDateKey, yr, 12, 31
    mov edx, pOutMax
    mov [edx], eax
    mov eax, 1
    ret

@chkMonthPart:
    cmp BYTE PTR [esi], '-'
    je  @advSep
    cmp BYTE PTR [esi], '/'
    jne @notDate
@advSep:
    inc esi
    xor ebx, ebx
    mov ecx, 2
@moLp:
    movzx eax, BYTE PTR [esi]
    cmp al, '0'
    jb  @notDate
    cmp al, '9'
    ja  @notDate
    sub eax, '0'
    imul ebx, 10
    add ebx, eax
    inc esi
    dec ecx
    jnz @moLp

    cmp BYTE PTR [esi], 0
    jne @notDate
    cmp ebx, 1
    jb  @notDate
    cmp ebx, 12
    ja  @notDate
    mov mo, ebx

    INVOKE MakeDateKey, yr, mo, 1
    mov edx, pOutMin
    mov [edx], eax
    INVOKE MakeDateKey, yr, mo, 31
    mov edx, pOutMax
    mov [edx], eax
    mov eax, 1
    ret

@notDate:
    xor eax, eax
    ret
ParsePartialDateRange ENDP

AutoEnsureWholeSystemConfig PROC
    INVOKE LoadSettingsFromDisk
    cmp g_Settings.isConfigured, 1
    je  @checkUpgrade

    INVOKE InitDefaultSettings
    mov g_Settings.isConfigured, 1
    mov g_Settings.monitoringState, MON_STATE_RUNNING
    mov g_Settings.autoStartup, 1
    mov g_Settings.recordWindowTitles, 1
    mov g_Settings.idleThresholdSec, 60
    INVOKE AutoPopulateDefaultUserFolders
    INVOKE SaveSettingsToDisk
    INVOKE ApplyAutoStartupSetting
    ret

@checkUpgrade:

    cmp g_Settings.reservedPad[0], 1
    je  @syncStartup
    cmp g_Settings.monitoredFolderCount, 0
    jne @markSeeded
    INVOKE AutoPopulateDefaultUserFolders
@markSeeded:
    mov g_Settings.reservedPad[0], 1
    INVOKE SaveSettingsToDisk
@syncStartup:
    INVOKE ApplyAutoStartupSetting
    ret
AutoEnsureWholeSystemConfig ENDP
