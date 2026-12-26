; REWORK - src\mod_restore.asm

MAX_DATE_APP_GROUPS     = 256

DATE_APP_GROUP STRUCT
    dateKey             DWORD ?
    totalActiveSec      DWORD ?
    projectCount        DWORD ?
    appName             BYTE MAX_NAME_LEN DUP(?)
    exeName             BYTE MAX_NAME_LEN DUP(?)
    exePath             BYTE MAX_PATH_LEN DUP(?)
    projectsPreview     BYTE MAX_TITLE_LEN DUP(?)
DATE_APP_GROUP ENDS

.data
g_DateAppGroups         DATE_APP_GROUP MAX_DATE_APP_GROUPS DUP(<>)
g_DateAppGroupCount     DWORD 0

g_RestoreItems          RESTORE_ITEM MAX_RESTORE_ITEMS DUP(<>)
g_RestoreItemCount      DWORD 0
g_RestoreContextTitle   BYTE MAX_TITLE_LEN DUP(0)

szExplorerExeChk        BYTE "explorer.exe", 0
szDashboardExeChk       BYTE "rework.exe", 0
szUntitledSkipChk       BYTE "(Untitled Window)", 0

szResRibbonTitle        BYTE "REWORK - OPEN PAST WORK (APPS & PROJECTS)", 0
szFmtResCountRight      BYTE "Item %u of %u", 0
szResFilterAllLbl       BYTE "Showing: ALL DATES  |  Select an App & Press [Enter] to Pick Its Project/File", 0
szFmtResFilterActive    BYTE "Date Filter: %s   (Press [A] to Show All Dates)", 0

szResCardGroups         BYTE "STEP 1: SELECT DATE & APPLICATION (Date | Application | Time | Projects)", 0
szResEmptyGroups        BYTE "No app activity matches this date yet. Press [A] for All Dates or open an app!", 0
szResFooterGroups       BYTE " [Up/Down/PgUp/PgDn] Select App   [Enter] View Projects   [D] Pick Date   [A] All   [Esc] Back", 0
szPromptDateFilter      BYTE "  Enter Date (YYYY-MM-DD), Month (YYYY-MM), or Year (YYYY): ", 0

szDrillRibbonTitle      BYTE "SELECT PROJECT / FILE TO OPEN", 0
szDrillCardHdr          BYTE "STEP 2: PRESS [Enter] TO OPEN SELECTED PROJECT  ([B] Save Shortcut)", 0
szDrillFooter           BYTE " [Up/Down] Select Project     [Enter] OPEN THIS PROJECT     [B] Save Shortcut     [Esc] Back", 0
szDrillStatusHint       BYTE "Tip: Pressing [Enter] opens ONLY the highlighted project/file (not other apps).", 0
szFmtDrillOpenedOk      BYTE "Opened: %s", 0
szDrillMissingErr       BYTE "Cannot open: This file or folder was moved or deleted from disk!", 0

szFmtGroupRow           BYTE "%s  %-21s %-9s ", 0
szFmtProjRow            BYTE "%02u:%02u  %-9s %-8s ", 0
szReadyTag              BYTE "[READY]", 0
szMissingTag            BYTE "[MOVED]", 0
szLaunchAppOnlyNote     BYTE "(Opens Application)", 0

.code

BuildDateAppGroups PROC USES eax ebx edx esi edi,
    minDate:DWORD,
    maxDate:DWORD

    LOCAL remCnt:DWORD
    LOCAL gIdx:DWORD
    LOCAL matchedGrp:DWORD

    mov g_DateAppGroupCount, 0
    cmp g_MemActivityCount, 0
    je  @done

    mov eax, g_MemActivityCount
    mov remCnt, eax
    dec eax
    imul eax, SIZEOF ACTIVITY_RECORD
    lea esi, g_MemActivities
    add esi, eax

@actRevLp:
    cmp remCnt, 0
    je  @done

    mov eax, (ACTIVITY_RECORD PTR [esi]).dateKey
    cmp eax, minDate
    jb  @prevAct
    cmp eax, maxDate
    ja  @prevAct

    INVOKE StrEqualsI, ADDR (ACTIVITY_RECORD PTR [esi]).exeName, ADDR szDashboardExeChk
    test eax, eax
    jnz @prevAct
    INVOKE StrStartsWithI, ADDR (ACTIVITY_RECORD PTR [esi]).windowTitle, ADDR szReworkSelfPrefix
    test eax, eax
    jnz @prevAct

    mov gIdx, 0
    mov matchedGrp, 0FFFFFFFFh
    lea edi, g_DateAppGroups
@findGrp:
    mov eax, gIdx
    cmp eax, g_DateAppGroupCount
    jae @afterFindGrp

    mov ebx, (DATE_APP_GROUP PTR [edi]).dateKey
    cmp ebx, (ACTIVITY_RECORD PTR [esi]).dateKey
    jne @nextGrp
    INVOKE StrEqualsI, ADDR (DATE_APP_GROUP PTR [edi]).exeName, ADDR (ACTIVITY_RECORD PTR [esi]).exeName
    test eax, eax
    jz  @nextGrp
    mov eax, gIdx
    mov matchedGrp, eax
    jmp @afterFindGrp

@nextGrp:
    add edi, SIZEOF DATE_APP_GROUP
    inc gIdx
    jmp @findGrp

@afterFindGrp:
    cmp matchedGrp, 0FFFFFFFFh
    jne @updateExistingGrp

    cmp g_DateAppGroupCount, MAX_DATE_APP_GROUPS
    jae @prevAct

    mov eax, g_DateAppGroupCount
    imul eax, SIZEOF DATE_APP_GROUP
    lea edi, g_DateAppGroups
    add edi, eax

    INVOKE ZeroMemoryBuf, edi, SIZEOF DATE_APP_GROUP
    mov eax, (ACTIVITY_RECORD PTR [esi]).dateKey
    mov (DATE_APP_GROUP PTR [edi]).dateKey, eax
    mov eax, (ACTIVITY_RECORD PTR [esi]).activeDurationSec
    mov (DATE_APP_GROUP PTR [edi]).totalActiveSec, eax
    mov (DATE_APP_GROUP PTR [edi]).projectCount, 0
    INVOKE SafeStrCopy, ADDR (DATE_APP_GROUP PTR [edi]).appName, ADDR (ACTIVITY_RECORD PTR [esi]).appName, MAX_NAME_LEN
    INVOKE SafeStrCopy, ADDR (DATE_APP_GROUP PTR [edi]).exeName, ADDR (ACTIVITY_RECORD PTR [esi]).exeName, MAX_NAME_LEN
    INVOKE SafeStrCopy, ADDR (DATE_APP_GROUP PTR [edi]).exePath, ADDR (ACTIVITY_RECORD PTR [esi]).exePath, MAX_PATH_LEN
    inc g_DateAppGroupCount
    jmp @appendPreviewIfUseful

@updateExistingGrp:
    mov eax, (ACTIVITY_RECORD PTR [esi]).activeDurationSec
    add (DATE_APP_GROUP PTR [edi]).totalActiveSec, eax

@appendPreviewIfUseful:

    cmp (ACTIVITY_RECORD PTR [esi]).windowTitle[0], 0
    je  @prevAct
    INVOKE StrEqualsI, ADDR (ACTIVITY_RECORD PTR [esi]).windowTitle, ADDR (DATE_APP_GROUP PTR [edi]).appName
    test eax, eax
    jnz @prevAct
    INVOKE StrEqualsI, ADDR (ACTIVITY_RECORD PTR [esi]).windowTitle, ADDR szUntitledSkipChk
    test eax, eax
    jnz @prevAct

    cmp (DATE_APP_GROUP PTR [edi]).projectsPreview[0], 0
    jne @chkPreviewDup
    mov (DATE_APP_GROUP PTR [edi]).projectCount, 1
    INVOKE SafeStrCopy, ADDR (DATE_APP_GROUP PTR [edi]).projectsPreview, ADDR (ACTIVITY_RECORD PTR [esi]).windowTitle, MAX_TITLE_LEN
    jmp @prevAct

@chkPreviewDup:
    INVOKE StrContainsI, ADDR (DATE_APP_GROUP PTR [edi]).projectsPreview, ADDR (ACTIVITY_RECORD PTR [esi]).windowTitle
    test eax, eax
    jnz @prevAct

    inc (DATE_APP_GROUP PTR [edi]).projectCount
    INVOKE SafeStrCat, ADDR (DATE_APP_GROUP PTR [edi]).projectsPreview, ADDR szCommaSep, MAX_TITLE_LEN
    INVOKE SafeStrCat, ADDR (DATE_APP_GROUP PTR [edi]).projectsPreview, ADDR (ACTIVITY_RECORD PTR [esi]).windowTitle, MAX_TITLE_LEN

@prevAct:
    sub esi, SIZEOF ACTIVITY_RECORD
    dec remCnt
    jmp @actRevLp

@done:

    mov gIdx, 0
    lea edi, g_DateAppGroups
@fillFallbackLp:
    mov eax, gIdx
    cmp eax, g_DateAppGroupCount
    jae @retGroups
    cmp (DATE_APP_GROUP PTR [edi]).projectsPreview[0], 0
    jne @nextFill
    mov (DATE_APP_GROUP PTR [edi]).projectCount, 1
    INVOKE SafeStrCopy, ADDR (DATE_APP_GROUP PTR [edi]).projectsPreview, ADDR (DATE_APP_GROUP PTR [edi]).appName, MAX_TITLE_LEN
@nextFill:
    add edi, SIZEOF DATE_APP_GROUP
    inc gIdx
    jmp @fillFallbackLp

@retGroups:
    ret
BuildDateAppGroups ENDP

BuildProjectsForAppOnDate PROC USES eax ebx edx esi edi,
    targetDateKey:DWORD,
    pExeName:PTR BYTE,
    pAppName:PTR BYTE

    LOCAL remCnt:DWORD
    LOCAL rIdx:DWORD
    LOCAL hasRealProjects:DWORD

    mov g_RestoreItemCount, 0
    INVOKE ZeroMemoryBuf, ADDR g_RestoreItems, SIZEOF g_RestoreItems
    INVOKE SafeStrCopy, ADDR g_RestoreContextTitle, pAppName, MAX_TITLE_LEN

    mov hasRealProjects, 0
    cmp g_MemActivityCount, 0
    je  @done

    mov eax, g_MemActivityCount
    mov remCnt, eax
    lea esi, g_MemActivities
@preChkLp:
    cmp remCnt, 0
    je  @startCollect
    mov eax, (ACTIVITY_RECORD PTR [esi]).dateKey
    cmp eax, targetDateKey
    jne @nextPre
    INVOKE StrEqualsI, ADDR (ACTIVITY_RECORD PTR [esi]).exeName, pExeName
    test eax, eax
    jz  @nextPre
    cmp (ACTIVITY_RECORD PTR [esi]).projectPath[0], 0
    je  @nextPre
    mov hasRealProjects, 1
    jmp @startCollect
@nextPre:
    add esi, SIZEOF ACTIVITY_RECORD
    dec remCnt
    jmp @preChkLp

@startCollect:
    mov eax, g_MemActivityCount
    mov remCnt, eax
    dec eax
    imul eax, SIZEOF ACTIVITY_RECORD
    lea esi, g_MemActivities
    add esi, eax

@collectRevLp:
    cmp remCnt, 0
    je  @done

    mov eax, (ACTIVITY_RECORD PTR [esi]).dateKey
    cmp eax, targetDateKey
    jne @prevCollect
    INVOKE StrEqualsI, ADDR (ACTIVITY_RECORD PTR [esi]).exeName, pExeName
    test eax, eax
    jz  @prevCollect

    cmp hasRealProjects, 1
    jne @dedupCheck
    cmp (ACTIVITY_RECORD PTR [esi]).projectPath[0], 0
    je  @prevCollect

@dedupCheck:
    mov rIdx, 0
    lea edi, g_RestoreItems
@dupLp:
    mov eax, rIdx
    cmp eax, g_RestoreItemCount
    jae @insertProjItem

    cmp (ACTIVITY_RECORD PTR [esi]).projectPath[0], 0
    je  @cmpByTitle
    INVOKE StrEqualsI, ADDR (RESTORE_ITEM PTR [edi]).targetPath, ADDR (ACTIVITY_RECORD PTR [esi]).projectPath
    test eax, eax
    jnz @mergeDuration
    jmp @nextDup

@cmpByTitle:
    INVOKE StrEqualsI, ADDR (RESTORE_ITEM PTR [edi]).displayLabel, ADDR (ACTIVITY_RECORD PTR [esi]).windowTitle
    test eax, eax
    jnz @mergeDuration

@nextDup:
    add edi, SIZEOF RESTORE_ITEM
    inc rIdx
    jmp @dupLp

@mergeDuration:
    mov eax, (ACTIVITY_RECORD PTR [esi]).activeDurationSec
    add (RESTORE_ITEM PTR [edi]).durationSec, eax
    jmp @prevCollect

@insertProjItem:
    cmp g_RestoreItemCount, MAX_RESTORE_ITEMS
    jae @prevCollect

    mov eax, g_RestoreItemCount
    imul eax, SIZEOF RESTORE_ITEM
    lea edi, g_RestoreItems
    add edi, eax

    mov (RESTORE_ITEM PTR [edi]).itemType, RESTORE_TYPE_FILE
    mov eax, (ACTIVITY_RECORD PTR [esi]).activeDurationSec
    mov (RESTORE_ITEM PTR [edi]).durationSec, eax
    mov ax, (ACTIVITY_RECORD PTR [esi]).startHour
    mov (RESTORE_ITEM PTR [edi]).hour, ax
    mov ax, (ACTIVITY_RECORD PTR [esi]).startMinute
    mov (RESTORE_ITEM PTR [edi]).minute, ax

    INVOKE SafeStrCopy, ADDR (RESTORE_ITEM PTR [edi]).appName, ADDR (ACTIVITY_RECORD PTR [esi]).appName, MAX_NAME_LEN
    INVOKE SafeStrCopy, ADDR (RESTORE_ITEM PTR [edi]).displayLabel, ADDR (ACTIVITY_RECORD PTR [esi]).windowTitle, MAX_TITLE_LEN
    INVOKE SafeStrCopy, ADDR (RESTORE_ITEM PTR [edi]).exePath, ADDR (ACTIVITY_RECORD PTR [esi]).exePath, MAX_PATH_LEN
    INVOKE SafeStrCopy, ADDR (RESTORE_ITEM PTR [edi]).targetPath, ADDR (ACTIVITY_RECORD PTR [esi]).projectPath, MAX_PATH_LEN

    cmp (RESTORE_ITEM PTR [edi]).targetPath[0], 0
    je  @chkExeAvail
    INVOKE PathExistsCheck, ADDR (RESTORE_ITEM PTR [edi]).targetPath
    mov (RESTORE_ITEM PTR [edi]).isAvailable, eax
    inc g_RestoreItemCount
    jmp @prevCollect

@chkExeAvail:
    INVOKE PathExistsCheck, ADDR (RESTORE_ITEM PTR [edi]).exePath
    mov (RESTORE_ITEM PTR [edi]).isAvailable, eax
    inc g_RestoreItemCount

@prevCollect:
    sub esi, SIZEOF ACTIVITY_RECORD
    dec remCnt
    jmp @collectRevLp

@done:
    ret
BuildProjectsForAppOnDate ENDP

RunAppProjectsDrilldown PROC USES eax ebx edx esi
    LOCAL selIdx:DWORD
    LOCAL startRow:DWORD
    LOCAL visIdx:DWORD
    LOCAL shownCnt:DWORD
    LOCAL durBuf[20]:BYTE
    LOCAL rowText[512]:BYTE
    LOCAL statusLine[256]:BYTE
    LOCAL statusAttr:DWORD
    LOCAL hr:DWORD
    LOCAL mn:DWORD
    LOCAL pTag:DWORD

    cmp g_RestoreItemCount, 0
    je  @exitDrill

    mov selIdx, 0
    mov startRow, 0
    INVOKE SafeStrCopy, ADDR statusLine, ADDR szDrillStatusHint, 250
    mov statusAttr, CLR_DIM

@drillLoop:
    mov eax, selIdx
    cmp eax, startRow
    jae @chkBot
    mov startRow, eax
@chkBot:
    mov ebx, startRow
    add ebx, 11
    cmp eax, ebx
    jbe @drawDrill
    sub eax, 11
    mov startRow, eax

@drawDrill:
    INVOKE UiDrawTopRibbon, ADDR szDrillRibbonTitle, ADDR g_RestoreContextTitle
    INVOKE UiCardTop, ADDR szDrillCardHdr

    mov shownCnt, 0
    mov eax, startRow
    mov visIdx, eax

@rowLp:
    mov eax, visIdx
    cmp eax, g_RestoreItemCount
    jae @endDrillRows
    cmp shownCnt, 12
    jae @endDrillRows

    imul eax, SIZEOF RESTORE_ITEM
    lea esi, g_RestoreItems
    add esi, eax

    movzx eax, (RESTORE_ITEM PTR [esi]).hour
    mov hr, eax
    movzx eax, (RESTORE_ITEM PTR [esi]).minute
    mov mn, eax
    INVOKE FormatDurationStr, (RESTORE_ITEM PTR [esi]).durationSec, ADDR durBuf

    mov pTag, OFFSET szReadyTag
    cmp (RESTORE_ITEM PTR [esi]).isAvailable, 1
    je  @fmtPrefix
    mov pTag, OFFSET szMissingTag

@fmtPrefix:
    INVOKE wsprintf, ADDR rowText, ADDR szFmtProjRow, hr, mn, ADDR durBuf, pTag
    INVOKE SafeStrCat, ADDR rowText, ADDR (RESTORE_ITEM PTR [esi]).displayLabel, 500

    cmp (RESTORE_ITEM PTR [esi]).targetPath[0], 0
    je  @noPathNote
    INVOKE SafeStrCat, ADDR rowText, ADDR szArrowSep, 500
    INVOKE SafeStrCat, ADDR rowText, ADDR (RESTORE_ITEM PTR [esi]).targetPath, 500
    jmp @emitRow

@noPathNote:
    INVOKE SafeStrCat, ADDR rowText, ADDR szCommaSep, 500
    INVOKE SafeStrCat, ADDR rowText, ADDR szLaunchAppOnlyNote, 500

@emitRow:
    mov ebx, 0
    mov eax, visIdx
    cmp eax, selIdx
    jne @drawRow
    mov ebx, 1
@drawRow:
    INVOKE UiDrawMenuRow, ADDR rowText, ebx

    inc visIdx
    inc shownCnt
    jmp @rowLp

@endDrillRows:
    INVOKE UiCardDivider
    INVOKE UiCardTextLine, ADDR statusLine, statusAttr
    INVOKE UiCardBottom
    INVOKE UiDrawFooterBar, ADDR szDrillFooter

    call UiWaitKeyAction
    cmp eax, VK_ESCAPE
    je  @exitDrill
    cmp edx, '0'
    je  @exitDrill
    cmp eax, VK_UP
    je  @drillUp
    cmp eax, VK_DOWN
    je  @drillDown
    cmp eax, VK_RETURN
    je  @launchSingleSelected
    cmp edx, 'B'
    je  @saveSelectedShortcut
    cmp edx, 'S'
    je  @saveSelectedShortcut
    jmp @drillLoop

@drillUp:
    cmp selIdx, 0
    je  @drillLoop
    dec selIdx
    jmp @drillLoop

@drillDown:
    mov eax, selIdx
    inc eax
    cmp eax, g_RestoreItemCount
    jae @drillLoop
    mov selIdx, eax
    jmp @drillLoop

@launchSingleSelected:
    mov eax, selIdx
    imul eax, SIZEOF RESTORE_ITEM
    lea esi, g_RestoreItems
    add esi, eax

    INVOKE LaunchProjectWithApp, \
        ADDR (RESTORE_ITEM PTR [esi]).exePath, \
        ADDR (RESTORE_ITEM PTR [esi]).targetPath
    test eax, eax
    jz  @launchFailed

    INVOKE wsprintf, ADDR statusLine, ADDR szFmtDrillOpenedOk, ADDR (RESTORE_ITEM PTR [esi]).displayLabel
    mov statusAttr, CLR_OK
    jmp @drillLoop

@launchFailed:
    INVOKE SafeStrCopy, ADDR statusLine, ADDR szDrillMissingErr, 250
    mov statusAttr, CLR_ERR
    jmp @drillLoop

@saveSelectedShortcut:
    mov eax, selIdx
    imul eax, SIZEOF RESTORE_ITEM
    lea esi, g_RestoreItems
    add esi, eax
    INVOKE SaveQuickProjectShortcut, \
        ADDR (RESTORE_ITEM PTR [esi]).displayLabel, \
        ADDR (RESTORE_ITEM PTR [esi]).exePath, \
        ADDR (RESTORE_ITEM PTR [esi]).targetPath
    jmp @drillLoop

@exitDrill:
    ret
RunAppProjectsDrilldown ENDP

MenuWorkspacesScreen PROC USES eax ebx edx esi
    LOCAL selIdx:DWORD
    LOCAL iIdx:DWORD
    LOCAL rowText[512]:BYTE
    LOCAL pExeFirst:DWORD

    mov selIdx, 0

@reloadWs:
    INVOKE ReloadAllHistoryData

    mov g_ActiveWsCount, 0
    mov iIdx, 0
    lea esi, g_MemWorkspaces
@idxLp:
    mov eax, iIdx
    cmp eax, g_MemWorkspaceCount
    jae @clampSel
    cmp (WORKSPACE_RECORD PTR [esi]).isActiveRecord, 1
    jne @nextIdx
    mov ebx, g_ActiveWsCount
    mov g_ActiveWsIndices[ebx * 4], eax
    inc g_ActiveWsCount
@nextIdx:
    add esi, SIZEOF WORKSPACE_RECORD
    inc iIdx
    jmp @idxLp

@clampSel:
    cmp g_ActiveWsCount, 0
    je  @zeroSel
    mov eax, selIdx
    cmp eax, g_ActiveWsCount
    jb  @drawScreen
    mov eax, g_ActiveWsCount
    dec eax
    mov selIdx, eax
    jmp @drawScreen
@zeroSel:
    mov selIdx, 0

@drawScreen:
    INVOKE UiDrawTopRibbon, ADDR szWsTopTitle, ADDR szWsTopRight

    INVOKE UiCardTop, ADDR szWsCardHelp
    INVOKE UiCardTextLine, ADDR szWsHelpLine1, CLR_ACCENT
    INVOKE UiCardTextLine, ADDR szWsHelpLine2, CLR_DEFAULT
    INVOKE UiCardBottom

    INVOKE UiCardTop, ADDR szWsCardList
    cmp g_ActiveWsCount, 0
    jne @drawWsRows
    INVOKE UiCardTextLine, ADDR szWsEmptyLine, CLR_WARN
    jmp @closeWsCard

@drawWsRows:
    mov iIdx, 0
@wsRowLp:
    mov eax, iIdx
    cmp eax, g_ActiveWsCount
    jae @closeWsCard

    mov ebx, g_ActiveWsIndices[eax * 4]
    imul ebx, SIZEOF WORKSPACE_RECORD
    lea esi, g_MemWorkspaces
    add esi, ebx

    INVOKE SafeStrCopy, ADDR rowText, ADDR (WORKSPACE_RECORD PTR [esi]).workspaceName, 500
    cmp (WORKSPACE_RECORD PTR [esi]).projectFolder[0], 0
    je  @emitWsRowPrep
    INVOKE SafeStrCat, ADDR rowText, ADDR szArrowSep, 500
    INVOKE SafeStrCat, ADDR rowText, ADDR (WORKSPACE_RECORD PTR [esi]).projectFolder, 500

@emitWsRowPrep:
    mov ebx, 0
    mov eax, iIdx
    cmp eax, selIdx
    jne @emitWsRow
    mov ebx, 1
@emitWsRow:
    INVOKE UiDrawMenuRow, ADDR rowText, ebx
    inc iIdx
    jmp @wsRowLp

@closeWsCard:
    INVOKE UiCardBottom
    INVOKE UiDrawFooterBar, ADDR szWsFooter

    call UiWaitKeyAction
    cmp eax, VK_ESCAPE
    je  @exitWs
    cmp edx, '0'
    je  @exitWs
    cmp edx, 'N'
    je  @newWs
    cmp eax, VK_UP
    je  @wsUp
    cmp eax, VK_DOWN
    je  @wsDown
    cmp eax, VK_RETURN
    je  @openWsNow
    cmp edx, 'D'
    je  @deleteWs
    jmp @drawScreen

@wsUp:
    cmp selIdx, 0
    je  @drawScreen
    dec selIdx
    jmp @drawScreen

@wsDown:
    mov eax, selIdx
    inc eax
    cmp eax, g_ActiveWsCount
    jae @drawScreen
    mov selIdx, eax
    jmp @drawScreen

@newWs:
    INVOKE CreateNewWorkspaceVisualFlow
    jmp @reloadWs

@openWsNow:
    cmp g_ActiveWsCount, 0
    je  @drawScreen
    mov eax, selIdx
    mov ebx, g_ActiveWsIndices[eax * 4]
    imul ebx, SIZEOF WORKSPACE_RECORD
    lea esi, g_MemWorkspaces
    add esi, ebx

    mov pExeFirst, 0
    cmp (WORKSPACE_RECORD PTR [esi]).appCount, 0
    je  @doLaunchSaved
    lea eax, (WORKSPACE_RECORD PTR [esi]).registeredApps
    mov pExeFirst, eax

@doLaunchSaved:
    INVOKE LaunchProjectWithApp, pExeFirst, ADDR (WORKSPACE_RECORD PTR [esi]).projectFolder
    jmp @drawScreen

@deleteWs:
    cmp g_ActiveWsCount, 0
    je  @drawScreen
    mov eax, selIdx
    mov ebx, g_ActiveWsIndices[eax * 4]
    imul ebx, SIZEOF WORKSPACE_RECORD
    lea esi, g_MemWorkspaces
    add esi, ebx
    mov (WORKSPACE_RECORD PTR [esi]).isActiveRecord, 0
    INVOKE SaveAllWorkspacesArray
    jmp @reloadWs

@exitWs:
    ret
MenuWorkspacesScreen ENDP

MenuWorkspaceRestoreScreen PROC USES eax ebx edx esi
    LOCAL filterMinDate:DWORD
    LOCAL filterMaxDate:DWORD
    LOCAL filterText[32]:BYTE
    LOCAL selIdx:DWORD
    LOCAL startRow:DWORD
    LOCAL visIdx:DWORD
    LOCAL shownCnt:DWORD
    LOCAL dateBuf[16]:BYTE
    LOCAL durBuf[20]:BYTE
    LOCAL rightBadge[48]:BYTE
    LOCAL rowBuf[512]:BYTE
    LOCAL dispPos:DWORD

    mov filterMinDate, 0
    mov filterMaxDate, 99999999
    mov filterText[0], 0
    mov selIdx, 0
    mov startRow, 0

@reloadGroups:
    INVOKE ReloadAllHistoryData
    INVOKE BuildDateAppGroups, filterMinDate, filterMaxDate

    cmp g_DateAppGroupCount, 0
    je  @zeroSel
    mov eax, selIdx
    cmp eax, g_DateAppGroupCount
    jb  @renderGroups
    mov eax, g_DateAppGroupCount
    dec eax
    mov selIdx, eax
    jmp @renderGroups
@zeroSel:
    mov selIdx, 0
    mov startRow, 0

@renderGroups:
    mov eax, selIdx
    cmp eax, startRow
    jae @chkBot
    mov startRow, eax
@chkBot:
    mov ebx, startRow
    add ebx, 10
    cmp eax, ebx
    jbe @drawGroupFrame
    sub eax, 10
    mov startRow, eax

@drawGroupFrame:
    mov dispPos, 0
    cmp g_DateAppGroupCount, 0
    je  @fmtBadge
    mov eax, selIdx
    inc eax
    mov dispPos, eax
@fmtBadge:
    INVOKE wsprintf, ADDR rightBadge, ADDR szFmtResCountRight, dispPos, g_DateAppGroupCount
    INVOKE UiDrawTopRibbon, ADDR szResRibbonTitle, ADDR rightBadge
    INVOKE UiCardTop, ADDR szResCardGroups

    cmp filterText[0], 0
    jne @activeFiltBar
    INVOKE UiCardTextLine, ADDR szResFilterAllLbl, CLR_ACCENT
    jmp @afterBar
@activeFiltBar:
    INVOKE wsprintf, ADDR rowBuf, ADDR szFmtResFilterActive, ADDR filterText
    INVOKE UiCardTextLine, ADDR rowBuf, CLR_WARN
@afterBar:
    INVOKE UiCardDivider

    cmp g_DateAppGroupCount, 0
    jne @printRows
    INVOKE UiCardTextLine, ADDR szResEmptyGroups, CLR_WARN
    jmp @finishGroupCard

@printRows:
    mov shownCnt, 0
    mov eax, startRow
    mov visIdx, eax

@grpRowLp:
    mov eax, visIdx
    cmp eax, g_DateAppGroupCount
    jae @finishGroupCard
    cmp shownCnt, 11
    jae @finishGroupCard

    imul eax, SIZEOF DATE_APP_GROUP
    lea esi, g_DateAppGroups
    add esi, eax

    INVOKE FormatDateKeyStr, (DATE_APP_GROUP PTR [esi]).dateKey, ADDR dateBuf
    INVOKE FormatDurationStr, (DATE_APP_GROUP PTR [esi]).totalActiveSec, ADDR durBuf

    INVOKE wsprintf, ADDR rowBuf, ADDR szFmtGroupRow, ADDR dateBuf, \
        ADDR (DATE_APP_GROUP PTR [esi]).appName, ADDR durBuf
    INVOKE SafeStrCat, ADDR rowBuf, ADDR (DATE_APP_GROUP PTR [esi]).projectsPreview, 500

    mov ebx, 0
    mov eax, visIdx
    cmp eax, selIdx
    jne @drawGrpLine
    mov ebx, 1
@drawGrpLine:
    INVOKE UiDrawMenuRow, ADDR rowBuf, ebx

    inc visIdx
    inc shownCnt
    jmp @grpRowLp

@finishGroupCard:
    INVOKE UiCardBottom
    INVOKE UiDrawFooterBar, ADDR szResFooterGroups

    call UiWaitKeyAction
    cmp eax, VK_ESCAPE
    je  @exitScreen
    cmp edx, '0'
    je  @exitScreen
    cmp eax, VK_UP
    je  @grpUp
    cmp eax, VK_DOWN
    je  @grpDown
    cmp eax, VK_PRIOR
    je  @grpPgUp
    cmp eax, VK_NEXT
    je  @grpPgDn
    cmp edx, 'D'
    je  @pickDate
    cmp edx, 'A'
    je  @showAllDates
    cmp eax, VK_RETURN
    je  @enterAppProjects
    jmp @renderGroups

@grpUp:
    cmp selIdx, 0
    je  @renderGroups
    dec selIdx
    jmp @renderGroups

@grpDown:
    mov eax, selIdx
    inc eax
    cmp eax, g_DateAppGroupCount
    jae @renderGroups
    mov selIdx, eax
    jmp @renderGroups

@grpPgUp:
    cmp selIdx, 10
    jb  @grpTop
    sub selIdx, 10
    jmp @renderGroups
@grpTop:
    mov selIdx, 0
    jmp @renderGroups

@grpPgDn:
    cmp g_DateAppGroupCount, 0
    je  @renderGroups
    mov eax, selIdx
    add eax, 10
    cmp eax, g_DateAppGroupCount
    jb  @setPg
    mov eax, g_DateAppGroupCount
    dec eax
@setPg:
    mov selIdx, eax
    jmp @renderGroups

@pickDate:
    call Crlf
    mov filterText[0], 0
    INVOKE UiPromptTextLine, ADDR szPromptDateFilter, ADDR filterText, 24
    test eax, eax
    jz  @renderGroups
    cmp filterText[0], 0
    je  @showAllDates
    INVOKE ParsePartialDateRange, ADDR filterText, ADDR filterMinDate, ADDR filterMaxDate
    test eax, eax
    jz  @showAllDates
    mov selIdx, 0
    mov startRow, 0
    jmp @reloadGroups

@showAllDates:
    mov filterMinDate, 0
    mov filterMaxDate, 99999999
    mov filterText[0], 0
    mov selIdx, 0
    mov startRow, 0
    jmp @reloadGroups

@enterAppProjects:
    cmp g_DateAppGroupCount, 0
    je  @renderGroups
    mov eax, selIdx
    imul eax, SIZEOF DATE_APP_GROUP
    lea esi, g_DateAppGroups
    add esi, eax
    INVOKE BuildProjectsForAppOnDate, \
        (DATE_APP_GROUP PTR [esi]).dateKey, \
        ADDR (DATE_APP_GROUP PTR [esi]).exeName, \
        ADDR (DATE_APP_GROUP PTR [esi]).appName
    INVOKE RunAppProjectsDrilldown
    jmp @reloadGroups

@exitScreen:
    ret
MenuWorkspaceRestoreScreen ENDP
