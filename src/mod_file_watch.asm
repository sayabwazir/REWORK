; REWORK - src\mod_file_watch.asm

MAX_SNAP_FILES          = 256

SNAP_FILE_ENTRY STRUCT
    inUse               DWORD ?
    seenThisScan        DWORD ?
    writeLo             DWORD ?
    writeHi             DWORD ?
    fileSizeLo          DWORD ?
    fileName            BYTE MAX_PATH_LEN DUP(?)
SNAP_FILE_ENTRY ENDS

.data
g_WatchActive           DWORD MAX_MONITORED_FOLDERS DUP(0)
g_WatchFolderPaths      BYTE (MAX_MONITORED_FOLDERS * MAX_PATH_LEN) DUP(0)
g_WatchCapacityFull     DWORD MAX_MONITORED_FOLDERS DUP(0)
g_SnapTable             SNAP_FILE_ENTRY (MAX_MONITORED_FOLDERS * MAX_SNAP_FILES) DUP(<>)
g_ActiveWatchCount      DWORD 0
g_LoadedFolderChecksum  DWORD 0

g_LastEvtFullPath       BYTE MAX_PATH_LEN DUP(0)
g_LastEvtAction         DWORD 0
g_LastEvtUptime         DWORD 0

szInternalDataSub       BYTE "\data\", 0
szTmpExtSub             BYTE ".tmp", 0
szBakExtSub             BYTE ".bak", 0
szCrDownloadSub         BYTE ".crdownload", 0
szPartExtSub            BYTE ".part", 0
szDesktopIniName        BYTE "desktop.ini", 0
szThumbsDbName          BYTE "thumbs.db", 0
szWildcardSuffix        BYTE "\*", 0
szDotSingle             BYTE ".", 0
szDotDouble             BYTE "..", 0

.code

IsIgnoredSystemOrTempFile PROC USES esi,
    pFileName:PTR BYTE

    mov esi, pFileName
    cmp BYTE PTR [esi], 0
    je  @ignore

    cmp BYTE PTR [esi], '~'
    jne @chkDots
    cmp BYTE PTR [esi + 1], '$'
    je  @ignore

@chkDots:
    INVOKE StrEqualsI, esi, ADDR szDotSingle
    test eax, eax
    jnz @ignore
    INVOKE StrEqualsI, esi, ADDR szDotDouble
    test eax, eax
    jnz @ignore
    INVOKE StrEqualsI, esi, ADDR szDesktopIniName
    test eax, eax
    jnz @ignore
    INVOKE StrEqualsI, esi, ADDR szThumbsDbName
    test eax, eax
    jnz @ignore
    INVOKE StrContainsI, esi, ADDR szTmpExtSub
    test eax, eax
    jnz @ignore
    INVOKE StrContainsI, esi, ADDR szBakExtSub
    test eax, eax
    jnz @ignore
    INVOKE StrContainsI, esi, ADDR szCrDownloadSub
    test eax, eax
    jnz @ignore
    INVOKE StrContainsI, esi, ADDR szPartExtSub
    test eax, eax
    jnz @ignore

    xor eax, eax
    ret

@ignore:
    mov eax, 1
    ret
IsIgnoredSystemOrTempFile ENDP

GetSnapSlotBasePtr PROC USES ebx,
    slotIdx:DWORD

    mov eax, slotIdx
    mov ebx, (MAX_SNAP_FILES * SIZEOF SNAP_FILE_ENTRY)
    mul ebx
    lea ebx, g_SnapTable
    add eax, ebx
    ret
GetSnapSlotBasePtr ENDP

BuildFullChildPath PROC USES eax edx,
    pFolder:PTR BYTE,
    pRelName:PTR BYTE,
    pOutFull:PTR BYTE

    INVOKE SafeStrCopy, pOutFull, pFolder, MAX_PATH_LEN
    INVOKE StrLenSafe, pOutFull
    test eax, eax
    jz  @done
    mov edx, pOutFull
    cmp BYTE PTR [edx + eax - 1], '\'
    je  @appendRel
    cmp eax, (MAX_PATH_LEN - 2)
    jae @appendRel
    mov BYTE PTR [edx + eax], '\'
    mov BYTE PTR [edx + eax + 1], 0
@appendRel:
    INVOKE SafeStrCat, pOutFull, pRelName, MAX_PATH_LEN
@done:
    ret
BuildFullChildPath ENDP

EmitFileHistoryEvent PROC USES ebx ecx edx esi edi,
    currentSessId:DWORD,
    actionCode:DWORD,
    pFolderPath:PTR BYTE,
    pRelName:PTR BYTE

    LOCAL fullAnsi[MAX_PATH_LEN]:BYTE
    LOCAL rec:FILE_EVENT_RECORD
    LOCAL stNow:SYSTEMTIME
    LOCAL yr:DWORD
    LOCAL mo:DWORD
    LOCAL dy:DWORD
    LOCAL currUp:DWORD

    INVOKE BuildFullChildPath, pFolderPath, pRelName, ADDR fullAnsi
    INVOKE StrContainsI, ADDR fullAnsi, ADDR szInternalDataSub
    test eax, eax
    jnz @filtered

    INVOKE GetUptimeSeconds
    mov currUp, eax
    mov eax, actionCode
    cmp eax, g_LastEvtAction
    jne @storeRec
    mov eax, currUp
    sub eax, g_LastEvtUptime
    cmp eax, 2
    ja  @storeRec
    INVOKE StrEqualsI, ADDR fullAnsi, ADDR g_LastEvtFullPath
    test eax, eax
    jnz @filtered

@storeRec:
    INVOKE SafeStrCopy, ADDR g_LastEvtFullPath, ADDR fullAnsi, MAX_PATH_LEN
    mov eax, actionCode
    mov g_LastEvtAction, eax
    mov eax, currUp
    mov g_LastEvtUptime, eax

    INVOKE ZeroMemoryBuf, ADDR rec, SIZEOF FILE_EVENT_RECORD
    mov rec.magic, MAGIC_FILEEVENT
    mov eax, currentSessId
    mov rec.sessionId, eax

    INVOKE MatchWorkspaceForFolder, pFolderPath
    mov rec.workspaceId, eax

    mov eax, actionCode
    mov rec.actionType, eax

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

    INVOKE SafeStrCopy, ADDR rec.fileName, pRelName, MAX_TITLE_LEN
    INVOKE SafeStrCopy, ADDR rec.folderPath, pFolderPath, MAX_PATH_LEN
    INVOKE SafeStrCopy, ADDR rec.fullPath, ADDR fullAnsi, MAX_PATH_LEN

    INVOKE AppendRecordToFile, ADDR szFileHistory, ADDR rec, SIZEOF FILE_EVENT_RECORD
    cmp eax, 0FFFFFFFFh
    je  @filtered
    mov eax, 1
    ret

@filtered:
    xor eax, eax
    ret
EmitFileHistoryEvent ENDP

SeedFolderSnapshot PROC USES eax ebx ecx edx esi edi,
    slotIdx:DWORD,
    pFolderPath:PTR BYTE

    LOCAL searchPat[MAX_PATH_LEN]:BYTE
    LOCAL wfd:WIN32_FIND_DATAA
    LOCAL hFind:DWORD
    LOCAL snapBase:DWORD
    LOCAL filledCnt:DWORD

    mov ebx, slotIdx
    mov g_WatchCapacityFull[ebx * 4], 0

    INVOKE GetSnapSlotBasePtr, slotIdx
    mov snapBase, eax
    INVOKE ZeroMemoryBuf, snapBase, (MAX_SNAP_FILES * SIZEOF SNAP_FILE_ENTRY)

    INVOKE SafeStrCopy, ADDR searchPat, pFolderPath, MAX_PATH_LEN
    INVOKE SafeStrCat, ADDR searchPat, ADDR szWildcardSuffix, MAX_PATH_LEN

    INVOKE FindFirstFileA, ADDR searchPat, ADDR wfd
    cmp eax, INVALID_HANDLE_VALUE
    je  @done
    mov hFind, eax
    mov filledCnt, 0
    mov edi, snapBase

@enumLp:
    test wfd.dwFileAttributes, FILE_ATTRIBUTE_DIRECTORY
    jnz @nextFind
    INVOKE IsIgnoredSystemOrTempFile, ADDR wfd.cFileName
    test eax, eax
    jnz @nextFind

    cmp filledCnt, MAX_SNAP_FILES
    jb  @insertSeed

    mov ebx, slotIdx
    mov g_WatchCapacityFull[ebx * 4], 1
    jmp @closeFind

@insertSeed:
    mov (SNAP_FILE_ENTRY PTR [edi]).inUse, 1
    mov (SNAP_FILE_ENTRY PTR [edi]).seenThisScan, 1
    mov eax, wfd.ftLastWriteTime.loDateTime
    mov (SNAP_FILE_ENTRY PTR [edi]).writeLo, eax
    mov eax, wfd.ftLastWriteTime.hiDateTime
    mov (SNAP_FILE_ENTRY PTR [edi]).writeHi, eax
    mov eax, wfd.nFileSizeLow
    mov (SNAP_FILE_ENTRY PTR [edi]).fileSizeLo, eax
    INVOKE SafeStrCopy, ADDR (SNAP_FILE_ENTRY PTR [edi]).fileName, ADDR wfd.cFileName, MAX_PATH_LEN

    add edi, SIZEOF SNAP_FILE_ENTRY
    inc filledCnt

@nextFind:
    INVOKE FindNextFileA, hFind, ADDR wfd
    test eax, eax
    jnz @enumLp

@closeFind:
    INVOKE FindClose, hFind
@done:
    ret
SeedFolderSnapshot ENDP

ScanFolderSnapshotDiff PROC USES ebx ecx edx esi edi,
    slotIdx:DWORD,
    pFolderPath:PTR BYTE,
    currentSessId:DWORD

    LOCAL searchPat[MAX_PATH_LEN]:BYTE
    LOCAL wfd:WIN32_FIND_DATAA
    LOCAL hFind:DWORD
    LOCAL snapBase:DWORD
    LOCAL evtCount:DWORD
    LOCAL iIdx:DWORD
    LOCAL jIdx:DWORD
    LOCAL isCapFull:DWORD

    mov evtCount, 0
    mov ebx, slotIdx
    mov eax, g_WatchCapacityFull[ebx * 4]
    mov isCapFull, eax

    INVOKE GetSnapSlotBasePtr, slotIdx
    mov snapBase, eax

    mov iIdx, 0
    mov esi, snapBase
@resetLp:
    cmp iIdx, MAX_SNAP_FILES
    jae @startFind
    cmp (SNAP_FILE_ENTRY PTR [esi]).inUse, 0
    je  @nxtReset
    mov (SNAP_FILE_ENTRY PTR [esi]).seenThisScan, 0
@nxtReset:
    add esi, SIZEOF SNAP_FILE_ENTRY
    inc iIdx
    jmp @resetLp

@startFind:
    INVOKE SafeStrCopy, ADDR searchPat, pFolderPath, MAX_PATH_LEN
    INVOKE SafeStrCat, ADDR searchPat, ADDR szWildcardSuffix, MAX_PATH_LEN

    INVOKE FindFirstFileA, ADDR searchPat, ADDR wfd
    cmp eax, INVALID_HANDLE_VALUE
    je  @done
    mov hFind, eax

@findLp:
    test wfd.dwFileAttributes, FILE_ATTRIBUTE_DIRECTORY
    jnz @findNext
    INVOKE IsIgnoredSystemOrTempFile, ADDR wfd.cFileName
    test eax, eax
    jnz @findNext

    mov iIdx, 0
    mov esi, snapBase
@lookupBase:
    cmp iIdx, MAX_SNAP_FILES
    jae @notInBaseline
    cmp (SNAP_FILE_ENTRY PTR [esi]).inUse, 1
    jne @advBase
    INVOKE StrEqualsI, ADDR (SNAP_FILE_ENTRY PTR [esi]).fileName, ADDR wfd.cFileName
    test eax, eax
    jnz @matchedBaseline
@advBase:
    add esi, SIZEOF SNAP_FILE_ENTRY
    inc iIdx
    jmp @lookupBase

@matchedBaseline:
    mov (SNAP_FILE_ENTRY PTR [esi]).seenThisScan, 1
    mov eax, wfd.ftLastWriteTime.loDateTime
    cmp eax, (SNAP_FILE_ENTRY PTR [esi]).writeLo
    jne @fileModified
    mov eax, wfd.ftLastWriteTime.hiDateTime
    cmp eax, (SNAP_FILE_ENTRY PTR [esi]).writeHi
    jne @fileModified
    mov eax, wfd.nFileSizeLow
    cmp eax, (SNAP_FILE_ENTRY PTR [esi]).fileSizeLo
    jne @fileModified
    jmp @findNext

@fileModified:
    mov eax, wfd.ftLastWriteTime.loDateTime
    mov (SNAP_FILE_ENTRY PTR [esi]).writeLo, eax
    mov eax, wfd.ftLastWriteTime.hiDateTime
    mov (SNAP_FILE_ENTRY PTR [esi]).writeHi, eax
    mov eax, wfd.nFileSizeLow
    mov (SNAP_FILE_ENTRY PTR [esi]).fileSizeLo, eax

    INVOKE EmitFileHistoryEvent, currentSessId, FILE_ACTION_MODIFIED, pFolderPath, ADDR wfd.cFileName
    add evtCount, eax
    jmp @findNext

@notInBaseline:

    cmp isCapFull, 1
    je  @findNext

    mov iIdx, 0
    mov edi, snapBase
@findFreeSlot:
    cmp iIdx, MAX_SNAP_FILES
    jae @markNowFull
    cmp (SNAP_FILE_ENTRY PTR [edi]).inUse, 0
    je  @occupySlot
    add edi, SIZEOF SNAP_FILE_ENTRY
    inc iIdx
    jmp @findFreeSlot

@markNowFull:
    mov ebx, slotIdx
    mov g_WatchCapacityFull[ebx * 4], 1
    mov isCapFull, 1
    jmp @findNext

@occupySlot:
    mov (SNAP_FILE_ENTRY PTR [edi]).inUse, 1
    mov (SNAP_FILE_ENTRY PTR [edi]).seenThisScan, 2
    mov eax, wfd.ftLastWriteTime.loDateTime
    mov (SNAP_FILE_ENTRY PTR [edi]).writeLo, eax
    mov eax, wfd.ftLastWriteTime.hiDateTime
    mov (SNAP_FILE_ENTRY PTR [edi]).writeHi, eax
    mov eax, wfd.nFileSizeLow
    mov (SNAP_FILE_ENTRY PTR [edi]).fileSizeLo, eax
    INVOKE SafeStrCopy, ADDR (SNAP_FILE_ENTRY PTR [edi]).fileName, ADDR wfd.cFileName, MAX_PATH_LEN

@findNext:
    INVOKE FindNextFileA, hFind, ADDR wfd
    test eax, eax
    jnz @findLp

    INVOKE FindClose, hFind

    mov iIdx, 0
    mov esi, snapBase
@renOuter:
    cmp iIdx, MAX_SNAP_FILES
    jae @finalPassInit
    cmp (SNAP_FILE_ENTRY PTR [esi]).inUse, 1
    jne @nextRenOuter
    cmp (SNAP_FILE_ENTRY PTR [esi]).seenThisScan, 0
    jne @nextRenOuter

    mov jIdx, 0
    mov edi, snapBase
@renInner:
    cmp jIdx, MAX_SNAP_FILES
    jae @nextRenOuter
    cmp (SNAP_FILE_ENTRY PTR [edi]).inUse, 1
    jne @nextRenInner
    cmp (SNAP_FILE_ENTRY PTR [edi]).seenThisScan, 2
    jne @nextRenInner
    mov eax, (SNAP_FILE_ENTRY PTR [esi]).fileSizeLo
    cmp eax, (SNAP_FILE_ENTRY PTR [edi]).fileSizeLo
    jne @nextRenInner

    INVOKE EmitFileHistoryEvent, currentSessId, FILE_ACTION_RENAMED_OLD_NAME, \
        pFolderPath, ADDR (SNAP_FILE_ENTRY PTR [esi]).fileName
    add evtCount, eax
    INVOKE EmitFileHistoryEvent, currentSessId, FILE_ACTION_RENAMED_NEW_NAME, \
        pFolderPath, ADDR (SNAP_FILE_ENTRY PTR [edi]).fileName
    add evtCount, eax

    mov (SNAP_FILE_ENTRY PTR [esi]).inUse, 0
    mov (SNAP_FILE_ENTRY PTR [edi]).seenThisScan, 1
    jmp @nextRenOuter

@nextRenInner:
    add edi, SIZEOF SNAP_FILE_ENTRY
    inc jIdx
    jmp @renInner

@nextRenOuter:
    add esi, SIZEOF SNAP_FILE_ENTRY
    inc iIdx
    jmp @renOuter

@finalPassInit:

    mov iIdx, 0
    mov esi, snapBase
@finalPass:
    cmp iIdx, MAX_SNAP_FILES
    jae @done
    cmp (SNAP_FILE_ENTRY PTR [esi]).inUse, 1
    jne @nextFinal

    cmp (SNAP_FILE_ENTRY PTR [esi]).seenThisScan, 2
    je  @isCreated
    cmp (SNAP_FILE_ENTRY PTR [esi]).seenThisScan, 0
    je  @isDeleted
    jmp @nextFinal

@isCreated:
    INVOKE EmitFileHistoryEvent, currentSessId, FILE_ACTION_ADDED, \
        pFolderPath, ADDR (SNAP_FILE_ENTRY PTR [esi]).fileName
    add evtCount, eax
    mov (SNAP_FILE_ENTRY PTR [esi]).seenThisScan, 1
    jmp @nextFinal

@isDeleted:
    INVOKE EmitFileHistoryEvent, currentSessId, FILE_ACTION_REMOVED, \
        pFolderPath, ADDR (SNAP_FILE_ENTRY PTR [esi]).fileName
    add evtCount, eax
    mov (SNAP_FILE_ENTRY PTR [esi]).inUse, 0

@nextFinal:
    add esi, SIZEOF SNAP_FILE_ENTRY
    inc iIdx
    jmp @finalPass

@done:
    mov eax, evtCount
    ret
ScanFolderSnapshotDiff ENDP

ComputeFoldersChecksum PROC USES ebx ecx esi
    mov eax, g_Settings.monitoredFolderCount
    imul eax, 1315423911
    mov ebx, eax
    mov ecx, (MAX_MONITORED_FOLDERS * MAX_PATH_LEN)
    lea esi, g_Settings.monitoredFolders
@hashLp:
    movzx eax, BYTE PTR [esi]
    imul eax, ecx
    xor ebx, eax
    rol ebx, 3
    inc esi
    dec ecx
    jnz @hashLp
    mov eax, ebx
    ret
ComputeFoldersChecksum ENDP

CloseAllFolderWatchers PROC USES ecx edi
    INVOKE ZeroMemoryBuf, ADDR g_WatchActive, SIZEOF g_WatchActive
    mov g_ActiveWatchCount, 0
    ret
CloseAllFolderWatchers ENDP

InitFolderWatchers PROC USES ebx ecx edx esi edi
    LOCAL folderCnt:DWORD
    LOCAL idx:DWORD

    INVOKE CloseAllFolderWatchers
    INVOKE ComputeFoldersChecksum
    mov g_LoadedFolderChecksum, eax

    mov eax, g_Settings.monitoredFolderCount
    cmp eax, MAX_MONITORED_FOLDERS
    jbe @cntOk
    mov eax, MAX_MONITORED_FOLDERS
@cntOk:
    mov folderCnt, eax
    test eax, eax
    jz  @done

    mov idx, 0
    lea esi, g_Settings.monitoredFolders
    lea edi, g_WatchFolderPaths
@openLp:
    mov eax, idx
    cmp eax, folderCnt
    jae @done
    cmp BYTE PTR [esi], 0
    je  @nextIter
    INVOKE IsDirectoryPath, esi
    test eax, eax
    jz  @nextIter

    INVOKE SafeStrCopy, edi, esi, MAX_PATH_LEN
    INVOKE SeedFolderSnapshot, idx, edi
    mov ebx, idx
    mov g_WatchActive[ebx * 4], 1
    inc g_ActiveWatchCount

@nextIter:
    add esi, MAX_PATH_LEN
    add edi, MAX_PATH_LEN
    inc idx
    jmp @openLp

@done:
    ret
InitFolderWatchers ENDP

SyncFolderWatchersIfChanged PROC
    INVOKE ComputeFoldersChecksum
    cmp eax, g_LoadedFolderChecksum
    je  @unchanged
    INVOKE InitFolderWatchers
@unchanged:
    ret
SyncFolderWatchersIfChanged ENDP

PollFolderWatchers PROC USES ebx esi,
    currentSessId:DWORD

    LOCAL slotIdx:DWORD
    LOCAL recordedCount:DWORD

    mov recordedCount, 0
    mov slotIdx, 0
    lea esi, g_WatchFolderPaths

@slotLp:
    mov ebx, slotIdx
    cmp ebx, MAX_MONITORED_FOLDERS
    jae @done
    cmp g_WatchActive[ebx * 4], 0
    je  @nextSlot

    INVOKE ScanFolderSnapshotDiff, slotIdx, esi, currentSessId
    add recordedCount, eax

@nextSlot:
    add esi, MAX_PATH_LEN
    inc slotIdx
    jmp @slotLp

@done:
    mov eax, recordedCount
    ret
PollFolderWatchers ENDP
