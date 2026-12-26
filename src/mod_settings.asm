; REWORK - src\mod_settings.asm

.data
szSetRibbonTitle        BYTE "REWORK - SETTINGS & PRIVACY CONTROLS", 0
szSetRibbonRight        BYTE "Change Anytime", 0
szSetCardMain           BYTE "SYSTEM & PRIVACY SWITCHES (Use [Up/Down] + [Enter] to Toggle/Open)", 0
szSetFooterMain         BYTE " [Up/Down] Select Setting       [Enter or Space] Change / Toggle       [Esc] Back", 0

szSetOpt1Run            BYTE "[1] Recording Status          :  [ RUNNING - FULL SYSTEM ]  (Enter = Pause)", 0
szSetOpt1Pause          BYTE "[1] Recording Status          :  [ PAUSED BY USER        ]  (Enter = Resume)", 0
szSetOpt1Stop           BYTE "[1] Recording Status          :  [ STOPPED               ]  (Enter = Start)", 0

szSetOpt2Online         BYTE "[2] Background Engine         :  [ ONLINE IN BACKGROUND  ]  (Enter = Stop Engine)", 0
szSetOpt2Offline        BYTE "[2] Background Engine         :  [ OFFLINE               ]  (Enter = Start Engine)", 0

szSetOpt3On             BYTE "[3] Auto-Start with Windows   :  [ ON  - AUTOMATIC       ]  (Enter = Turn OFF)", 0
szSetOpt3Off            BYTE "[3] Auto-Start with Windows   :  [ OFF - MANUAL          ]  (Enter = Turn ON)", 0

szSetOpt4On             BYTE "[4] Record Window Titles      :  [ ON  - FULL DETAIL     ]  (Enter = Hide Titles)", 0
szSetOpt4Off            BYTE "[4] Record Window Titles      :  [ OFF - PRIVACY HIDDEN  ]  (Enter = Turn ON)", 0

szFmtSetOpt5            BYTE "[5] Idle Detection Timer      :  [ %u Seconds ]             (Enter = Cycle Timer)", 0
szFmtSetOpt6            BYTE "[6] Monitored File Folders    :  [ %u Active Folders ]      (Enter = Add/Remove)", 0
szFmtSetOpt7            BYTE "[7] Excluded Privacy Apps     :  [ %u Excluded Apps ]       (Enter = Add/Remove)", 0
szSetOpt8Clear          BYTE "[8] Clear Data & Saved Items  :  [ Logs / Full Reset     ]  (Enter = Choose)", 0
szSetOpt9Back           BYTE "[0] Return to Main Dashboard", 0

szFldCardTitle          BYTE "MONITORED FOLDERS (App tracking is ALWAYS whole-system; these watch file edits)", 0
szFldFooter             BYTE " [Up/Down] Select   [A] Add Extra Folder   [D] Remove Selected   [Esc] Back", 0
szFldPromptAdd          BYTE "  Enter full folder path to add (e.g. D:\MyProjects): ", 0
szFldEmptyMsg           BYTE "No folders configured. Press [A] to add a folder.", 0

szExCardTitle           BYTE "EXCLUDED APPLICATIONS (These apps are NEVER recorded for privacy)", 0
szExFooter              BYTE " [Up/Down] Select   [A] Add Excluded App   [D] Remove Selected   [Esc] Back", 0
szExPromptAdd           BYTE "  Enter app or .exe name to exclude (e.g. whatsapp, keepass.exe): ", 0
szExEmptyMsg            BYTE "No excluded apps. Press [A] to hide a specific app from tracking.", 0

szWipeCardTitle         BYTE "CLEAR REWORK DATA (Your original PC documents & files are NEVER deleted!)", 0
szWipeOpt1              BYTE "  Press [1]  ->  Clear Activity & File Logs Only (Keep Saved Work Bundles)", 0
szWipeOpt2              BYTE "  Press [2]  ->  CLEAR EVERYTHING (Activity Logs + Saved Work Bundles)", 0
szWipeOptEsc            BYTE "  Press [Esc] -> Cancel and Keep All Data", 0

.code

EnsureBackgroundMonitorStarted PROC USES eax
    INVOKE IsMonitorRunningLive
    test eax, eax
    jnz @alreadyAlive

    INVOKE PathExistsCheck, ADDR g_MonitorFullExePath
    test eax, eax
    jz  @notFound

    INVOKE ShellExecuteA, 0, ADDR szShellVerbOpen, ADDR g_MonitorFullExePath, \
        0, ADDR g_AppDir, SW_HIDE
    INVOKE Sleep, 250
    mov eax, 1
    ret

@alreadyAlive:
    mov eax, 2
    ret
@notFound:
    xor eax, eax
    ret
EnsureBackgroundMonitorStarted ENDP

ManageFoldersVisualPanel PROC USES eax ebx edx esi edi
    LOCAL selIdx:DWORD
    LOCAL iIdx:DWORD
    LOCAL remIdx:DWORD
    LOCAL inputBuf[MAX_PATH_LEN]:BYTE

    mov selIdx, 0

@fldRedraw:
    INVOKE LoadSettingsFromDisk
    cmp g_Settings.monitoredFolderCount, 0
    je  @zeroF
    mov eax, selIdx
    cmp eax, g_Settings.monitoredFolderCount
    jb  @drawF
    mov eax, g_Settings.monitoredFolderCount
    dec eax
    mov selIdx, eax
    jmp @drawF
@zeroF:
    mov selIdx, 0

@drawF:
    INVOKE UiDrawTopRibbon, ADDR szSetRibbonTitle, ADDR szSetRibbonRight
    INVOKE UiCardTop, ADDR szFldCardTitle

    cmp g_Settings.monitoredFolderCount, 0
    jne @listF
    INVOKE UiCardTextLine, ADDR szFldEmptyMsg, CLR_WARN
    jmp @endFCard

@listF:
    mov iIdx, 0
    lea esi, g_Settings.monitoredFolders
@fLp:
    mov eax, iIdx
    cmp eax, g_Settings.monitoredFolderCount
    jae @endFCard
    mov ebx, 0
    cmp eax, selIdx
    jne @drawFRow
    mov ebx, 1
@drawFRow:
    INVOKE UiDrawMenuRow, esi, ebx
    add esi, MAX_PATH_LEN
    inc iIdx
    jmp @fLp

@endFCard:
    INVOKE UiCardBottom
    INVOKE UiDrawFooterBar, ADDR szFldFooter

    call UiWaitKeyAction
    cmp eax, VK_ESCAPE
    je  @exitF
    cmp edx, '0'
    je  @exitF
    cmp eax, VK_UP
    je  @fUp
    cmp eax, VK_DOWN
    je  @fDown
    cmp edx, 'A'
    je  @fAdd
    cmp edx, 'D'
    je  @fDel
    jmp @fldRedraw

@fUp:
    cmp selIdx, 0
    je  @fldRedraw
    dec selIdx
    jmp @fldRedraw
@fDown:
    mov eax, selIdx
    inc eax
    cmp eax, g_Settings.monitoredFolderCount
    jae @fldRedraw
    mov selIdx, eax
    jmp @fldRedraw

@fAdd:
    cmp g_Settings.monitoredFolderCount, MAX_MONITORED_FOLDERS
    jae @fldRedraw
    call Crlf
    INVOKE UiPromptTextLine, ADDR szFldPromptAdd, ADDR inputBuf, (MAX_PATH_LEN - 1)
    cmp inputBuf[0], 0
    je  @fldRedraw
    INVOKE IsDirectoryPath, ADDR inputBuf
    test eax, eax
    jz  @fldRedraw
    INVOKE AddFolderToMonitoredSettingsHelper, ADDR inputBuf
    jmp @fldRedraw

@fDel:
    cmp g_Settings.monitoredFolderCount, 0
    je  @fldRedraw
    mov eax, selIdx
    mov remIdx, eax
@shiftF:
    mov eax, remIdx
    inc eax
    cmp eax, g_Settings.monitoredFolderCount
    jae @decFCnt
    mov ebx, remIdx
    imul ebx, MAX_PATH_LEN
    lea edi, g_Settings.monitoredFolders
    add edi, ebx
    lea esi, [edi + MAX_PATH_LEN]
    INVOKE CopyMemoryBuf, edi, esi, MAX_PATH_LEN
    inc remIdx
    jmp @shiftF
@decFCnt:
    dec g_Settings.monitoredFolderCount
    mov eax, g_Settings.monitoredFolderCount
    imul eax, MAX_PATH_LEN
    lea edi, g_Settings.monitoredFolders
    add edi, eax
    INVOKE ZeroMemoryBuf, edi, MAX_PATH_LEN
    INVOKE SaveSettingsToDisk
    jmp @fldRedraw

@exitF:
    ret
ManageFoldersVisualPanel ENDP

ManageExclusionsVisualPanel PROC USES eax ebx edx esi edi
    LOCAL selIdx:DWORD
    LOCAL iIdx:DWORD
    LOCAL remIdx:DWORD
    LOCAL inputBuf[MAX_NAME_LEN]:BYTE

    mov selIdx, 0

@exRedraw:
    INVOKE LoadSettingsFromDisk
    cmp g_Settings.excludedAppCount, 0
    je  @zeroE
    mov eax, selIdx
    cmp eax, g_Settings.excludedAppCount
    jb  @drawE
    mov eax, g_Settings.excludedAppCount
    dec eax
    mov selIdx, eax
    jmp @drawE
@zeroE:
    mov selIdx, 0

@drawE:
    INVOKE UiDrawTopRibbon, ADDR szSetRibbonTitle, ADDR szSetRibbonRight
    INVOKE UiCardTop, ADDR szExCardTitle

    cmp g_Settings.excludedAppCount, 0
    jne @listE
    INVOKE UiCardTextLine, ADDR szExEmptyMsg, CLR_WARN
    jmp @endECard

@listE:
    mov iIdx, 0
    lea esi, g_Settings.excludedApps
@eLp:
    mov eax, iIdx
    cmp eax, g_Settings.excludedAppCount
    jae @endECard
    mov ebx, 0
    cmp eax, selIdx
    jne @drawERow
    mov ebx, 1
@drawERow:
    INVOKE UiDrawMenuRow, esi, ebx
    add esi, MAX_NAME_LEN
    inc iIdx
    jmp @eLp

@endECard:
    INVOKE UiCardBottom
    INVOKE UiDrawFooterBar, ADDR szExFooter

    call UiWaitKeyAction
    cmp eax, VK_ESCAPE
    je  @exitE
    cmp edx, '0'
    je  @exitE
    cmp eax, VK_UP
    je  @eUp
    cmp eax, VK_DOWN
    je  @eDown
    cmp edx, 'A'
    je  @eAdd
    cmp edx, 'D'
    je  @eDel
    jmp @exRedraw

@eUp:
    cmp selIdx, 0
    je  @exRedraw
    dec selIdx
    jmp @exRedraw
@eDown:
    mov eax, selIdx
    inc eax
    cmp eax, g_Settings.excludedAppCount
    jae @exRedraw
    mov selIdx, eax
    jmp @exRedraw

@eAdd:
    cmp g_Settings.excludedAppCount, MAX_EXCLUDED_APPS
    jae @exRedraw
    call Crlf
    INVOKE UiPromptTextLine, ADDR szExPromptAdd, ADDR inputBuf, (MAX_NAME_LEN - 1)
    cmp inputBuf[0], 0
    je  @exRedraw
    mov eax, g_Settings.excludedAppCount
    imul eax, MAX_NAME_LEN
    lea edi, g_Settings.excludedApps
    add edi, eax
    INVOKE SafeStrCopy, edi, ADDR inputBuf, MAX_NAME_LEN
    inc g_Settings.excludedAppCount
    INVOKE SaveSettingsToDisk
    jmp @exRedraw

@eDel:
    cmp g_Settings.excludedAppCount, 0
    je  @exRedraw
    mov eax, selIdx
    mov remIdx, eax
@shiftE:
    mov eax, remIdx
    inc eax
    cmp eax, g_Settings.excludedAppCount
    jae @decECnt
    mov ebx, remIdx
    imul ebx, MAX_NAME_LEN
    lea edi, g_Settings.excludedApps
    add edi, ebx
    lea esi, [edi + MAX_NAME_LEN]
    INVOKE CopyMemoryBuf, edi, esi, MAX_NAME_LEN
    inc remIdx
    jmp @shiftE
@decECnt:
    dec g_Settings.excludedAppCount
    mov eax, g_Settings.excludedAppCount
    imul eax, MAX_NAME_LEN
    lea edi, g_Settings.excludedApps
    add edi, eax
    INVOKE ZeroMemoryBuf, edi, MAX_NAME_LEN
    INVOKE SaveSettingsToDisk
    jmp @exRedraw

@exitE:
    ret
ManageExclusionsVisualPanel ENDP

MenuSettingsPrivacyScreen PROC USES eax ebx edx
    LOCAL selIdx:DWORD
    LOCAL isAlive:DWORD
    LOCAL rowBuf[256]:BYTE

    mov selIdx, 0

@redrawSet:
    INVOKE LoadSettingsFromDisk
    INVOKE IsMonitorRunningLive
    mov isAlive, eax

    INVOKE UiDrawTopRibbon, ADDR szSetRibbonTitle, ADDR szSetRibbonRight
    INVOKE UiCardTop, ADDR szSetCardMain

    mov ebx, 0
    cmp selIdx, 0
    jne @r0Txt
    mov ebx, 1
@r0Txt:
    cmp g_Settings.monitoringState, MON_STATE_RUNNING
    je  @r0Run
    cmp g_Settings.monitoringState, MON_STATE_PAUSED
    je  @r0Pause
    INVOKE UiDrawMenuRow, ADDR szSetOpt1Stop, ebx
    jmp @row1
@r0Run:
    INVOKE UiDrawMenuRow, ADDR szSetOpt1Run, ebx
    jmp @row1
@r0Pause:
    INVOKE UiDrawMenuRow, ADDR szSetOpt1Pause, ebx

@row1:
    mov ebx, 0
    cmp selIdx, 1
    jne @r1Txt
    mov ebx, 1
@r1Txt:
    cmp isAlive, 1
    je  @r1On
    INVOKE UiDrawMenuRow, ADDR szSetOpt2Offline, ebx
    jmp @row2
@r1On:
    INVOKE UiDrawMenuRow, ADDR szSetOpt2Online, ebx

@row2:
    mov ebx, 0
    cmp selIdx, 2
    jne @r2Txt
    mov ebx, 1
@r2Txt:
    cmp g_Settings.autoStartup, 1
    je  @r2On
    INVOKE UiDrawMenuRow, ADDR szSetOpt3Off, ebx
    jmp @row3
@r2On:
    INVOKE UiDrawMenuRow, ADDR szSetOpt3On, ebx

@row3:
    mov ebx, 0
    cmp selIdx, 3
    jne @r3Txt
    mov ebx, 1
@r3Txt:
    cmp g_Settings.recordWindowTitles, 1
    je  @r3On
    INVOKE UiDrawMenuRow, ADDR szSetOpt4Off, ebx
    jmp @row4
@r3On:
    INVOKE UiDrawMenuRow, ADDR szSetOpt4On, ebx

@row4:
    INVOKE wsprintf, ADDR rowBuf, ADDR szFmtSetOpt5, g_Settings.idleThresholdSec
    mov ebx, 0
    cmp selIdx, 4
    jne @r4Draw
    mov ebx, 1
@r4Draw:
    INVOKE UiDrawMenuRow, ADDR rowBuf, ebx

    INVOKE wsprintf, ADDR rowBuf, ADDR szFmtSetOpt6, g_Settings.monitoredFolderCount
    mov ebx, 0
    cmp selIdx, 5
    jne @r5Draw
    mov ebx, 1
@r5Draw:
    INVOKE UiDrawMenuRow, ADDR rowBuf, ebx

    INVOKE wsprintf, ADDR rowBuf, ADDR szFmtSetOpt7, g_Settings.excludedAppCount
    mov ebx, 0
    cmp selIdx, 6
    jne @r6Draw
    mov ebx, 1
@r6Draw:
    INVOKE UiDrawMenuRow, ADDR rowBuf, ebx

    mov ebx, 0
    cmp selIdx, 7
    jne @r7Draw
    mov ebx, 1
@r7Draw:
    INVOKE UiDrawMenuRow, ADDR szSetOpt8Clear, ebx

    mov ebx, 0
    cmp selIdx, 8
    jne @r8Draw
    mov ebx, 1
@r8Draw:
    INVOKE UiDrawMenuRow, ADDR szSetOpt9Back, ebx

    INVOKE UiCardBottom
    INVOKE UiDrawFooterBar, ADDR szSetFooterMain

    call UiWaitKeyAction
    cmp eax, VK_ESCAPE
    je  @exitSet
    cmp edx, '0'
    je  @exitSet
    cmp eax, VK_UP
    je  @setUp
    cmp eax, VK_DOWN
    je  @setDown
    cmp eax, VK_RETURN
    je  @activateRow
    cmp eax, VK_SPACE
    je  @activateRow
    cmp edx, '1'
    jb  @redrawSet
    cmp edx, '8'
    ja  @redrawSet
    sub edx, '1'
    mov selIdx, edx
    jmp @activateRow

@setUp:
    cmp selIdx, 0
    je  @wrapBottom
    dec selIdx
    jmp @redrawSet
@wrapBottom:
    mov selIdx, 8
    jmp @redrawSet

@setDown:
    cmp selIdx, 8
    je  @wrapTop
    inc selIdx
    jmp @redrawSet
@wrapTop:
    mov selIdx, 0
    jmp @redrawSet

@activateRow:
    mov eax, selIdx
    cmp eax, 0
    je  @actTogglePause
    cmp eax, 1
    je  @actToggleDaemon
    cmp eax, 2
    je  @actToggleStartup
    cmp eax, 3
    je  @actToggleTitles
    cmp eax, 4
    je  @actCycleIdle
    cmp eax, 5
    je  @actFolders
    cmp eax, 6
    je  @actExclusions
    cmp eax, 7
    je  @actWipeConfirm
    jmp @exitSet

@actTogglePause:
    cmp g_Settings.monitoringState, MON_STATE_RUNNING
    je  @makePaused
    mov g_Settings.monitoringState, MON_STATE_RUNNING
    INVOKE SaveSettingsToDisk
    INVOKE EnsureBackgroundMonitorStarted
    jmp @redrawSet
@makePaused:
    mov g_Settings.monitoringState, MON_STATE_PAUSED
    INVOKE SaveSettingsToDisk
    jmp @redrawSet

@actToggleDaemon:
    cmp isAlive, 1
    je  @stopDaemon
    mov g_Settings.monitoringState, MON_STATE_RUNNING
    INVOKE SaveSettingsToDisk
    INVOKE EnsureBackgroundMonitorStarted
    jmp @redrawSet
@stopDaemon:
    mov g_Settings.monitoringState, MON_STATE_STOPPED
    INVOKE SaveSettingsToDisk
    INVOKE Sleep, 1100
    jmp @redrawSet

@actToggleStartup:
    xor g_Settings.autoStartup, 1
    INVOKE SaveSettingsToDisk
    INVOKE ApplyAutoStartupSetting
    jmp @redrawSet

@actToggleTitles:
    xor g_Settings.recordWindowTitles, 1
    INVOKE SaveSettingsToDisk
    jmp @redrawSet

@actCycleIdle:
    mov eax, g_Settings.idleThresholdSec
    cmp eax, 30
    je  @to60
    cmp eax, 60
    je  @to120
    cmp eax, 120
    je  @to300
    mov g_Settings.idleThresholdSec, 30
    jmp @saveIdle
@to60:
    mov g_Settings.idleThresholdSec, 60
    jmp @saveIdle
@to120:
    mov g_Settings.idleThresholdSec, 120
    jmp @saveIdle
@to300:
    mov g_Settings.idleThresholdSec, 300
@saveIdle:
    INVOKE SaveSettingsToDisk
    jmp @redrawSet

@actFolders:
    INVOKE ManageFoldersVisualPanel
    jmp @redrawSet

@actExclusions:
    INVOKE ManageExclusionsVisualPanel
    jmp @redrawSet

@actWipeConfirm:
    INVOKE UiDrawTopRibbon, ADDR szSetRibbonTitle, ADDR szSetRibbonRight
    INVOKE UiCardTop, ADDR szWipeCardTitle
    INVOKE UiCardTextLine, ADDR szWipeOpt1, CLR_ACCENT
    INVOKE UiCardTextLine, ADDR szWipeOpt2, CLR_WARN
    INVOKE UiCardTextLine, ADDR szWipeOptEsc, CLR_DEFAULT
    INVOKE UiCardBottom

    call UiWaitKeyAction
    cmp edx, '1'
    je  @wipeLogsOnly
    cmp edx, '2'
    je  @wipeEverything
    jmp @redrawSet

@wipeEverything:

    INVOKE DeleteFileA, ADDR szFileWorkspaces
    INVOKE DeleteFileA, ADDR szFileWorkspacesBak
    mov g_Settings.nextWorkspaceId, 1
    mov g_Settings.activeWorkspaceId, 0

@wipeLogsOnly:
    INVOKE DeleteFileA, ADDR szFileSessions
    INVOKE DeleteFileA, ADDR szFileSessionsBak
    INVOKE DeleteFileA, ADDR szFileActivity
    INVOKE DeleteFileA, ADDR szFileActivityBak
    INVOKE DeleteFileA, ADDR szFileHistory
    INVOKE DeleteFileA, ADDR szFileHistoryBak
    INVOKE DeleteFileA, ADDR szFileSysHistory
    INVOKE DeleteFileA, ADDR szFileSysHistoryBak
    mov g_Settings.nextSessionId, 1
    INVOKE SaveSettingsToDisk
    INVOKE RefreshTrackerWorkspaces
    jmp @redrawSet

@exitSet:
    ret
MenuSettingsPrivacyScreen ENDP
