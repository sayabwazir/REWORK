; REWORK - include\structures.inc

MAGIC_SETTINGS          = 52574B53h
MAGIC_SESSION           = 52575345h
MAGIC_ACTIVITY          = 52574132h
MAGIC_SYSEVENT          = 52575359h
MAGIC_FILEEVENT         = 5257464Ch
MAGIC_WORKSPACE         = 52575750h
MAGIC_LIVESTATUS        = 52574C32h

DATA_SCHEMA_VERSION     = 1

MAX_MONITORED_FOLDERS   = 5
MAX_EXCLUDED_APPS       = 10
MAX_WS_FILES            = 5
MAX_WS_APPS             = 5

MAX_MEM_SESSIONS        = 512
MAX_MEM_ACTIVITIES      = 2048
MAX_MEM_FILEEVENTS      = 1024
MAX_MEM_WORKSPACES      = 64
MAX_APP_STATS           = 128
MAX_RESTORE_ITEMS       = 40

MON_STATE_STOPPED       = 0
MON_STATE_RUNNING       = 1
MON_STATE_PAUSED        = 2

SESS_STATUS_ACTIVE      = 1
SESS_STATUS_CLOSED      = 2
SESS_STATUS_INTERRUPTED = 3

SYSEVT_LOGIN_AUTOSTART  = 1
SYSEVT_MON_STARTED      = 2
SYSEVT_MON_PAUSED       = 3
SYSEVT_MON_RESUMED      = 4
SYSEVT_MON_STOPPED      = 5
SYSEVT_SHUTDOWN_SIGNAL  = 6
SYSEVT_UNEXPECTED_TERM  = 7
SYSEVT_HEARTBEAT        = 8
SYSEVT_RESTART_DETECTED = 9

RESTORE_TYPE_APP        = 1
RESTORE_TYPE_FOLDER     = 2
RESTORE_TYPE_FILE       = 3

SETTINGS_RECORD STRUCT
    magic                   DWORD ?
    version                 DWORD ?
    isConfigured            DWORD ?
    monitoringState         DWORD ?
    autoStartup             DWORD ?
    recordWindowTitles      DWORD ?
    idleThresholdSec        DWORD ?
    nextSessionId           DWORD ?
    nextWorkspaceId         DWORD ?
    activeWorkspaceId       DWORD ?
    monitoredFolderCount    DWORD ?
    monitoredFolders        BYTE (MAX_MONITORED_FOLDERS * MAX_PATH_LEN) DUP(?)
    excludedAppCount        DWORD ?
    excludedApps            BYTE (MAX_EXCLUDED_APPS * MAX_NAME_LEN) DUP(?)
    lastKnownBootEpoch      DWORD ?
    reservedPad             DWORD 8 DUP(?)
SETTINGS_RECORD ENDS

SESSION_RECORD STRUCT
    magic                   DWORD ?
    sessionId               DWORD ?
    workspaceId             DWORD ?
    status                  DWORD ?
    dateKey                 DWORD ?
    startYear               WORD ?
    startMonth              WORD ?
    startDay                WORD ?
    startHour               WORD ?
    startMinute             WORD ?
    startSecond             WORD ?
    endYear                 WORD ?
    endMonth                WORD ?
    endDay                  WORD ?
    endHour                 WORD ?
    endMinute               WORD ?
    endSecond               WORD ?
    totalDurationSec        DWORD ?
    activeDurationSec       DWORD ?
    idleDurationSec         DWORD ?
    appSwitchCount          DWORD ?
    fileEventCount          DWORD ?
    lastHeartbeatDate       DWORD ?
    lastHeartbeatTime       DWORD ?
    lastUptimeSec           DWORD ?
    sessionLabel            BYTE MAX_NAME_LEN DUP(?)
SESSION_RECORD ENDS

ACTIVITY_RECORD STRUCT
    magic                   DWORD ?
    sessionId               DWORD ?
    workspaceId             DWORD ?
    dateKey                 DWORD ?
    startYear               WORD ?
    startMonth              WORD ?
    startDay                WORD ?
    startHour               WORD ?
    startMinute             WORD ?
    startSecond             WORD ?
    endHour                 WORD ?
    endMinute               WORD ?
    endSecond               WORD ?
    wPad                    WORD ?
    activeDurationSec       DWORD ?
    appName                 BYTE MAX_NAME_LEN DUP(?)
    exeName                 BYTE MAX_NAME_LEN DUP(?)
    exePath                 BYTE MAX_PATH_LEN DUP(?)
    windowTitle             BYTE MAX_TITLE_LEN DUP(?)
    projectPath             BYTE MAX_PATH_LEN DUP(?)
ACTIVITY_RECORD ENDS

SYS_EVENT_RECORD STRUCT
    magic                   DWORD ?
    sessionId               DWORD ?
    eventType               DWORD ?
    dateKey                 DWORD ?
    year                    WORD ?
    month                   WORD ?
    day                     WORD ?
    hour                    WORD ?
    minute                  WORD ?
    second                  WORD ?
    uptimeSec               DWORD ?
    details                 BYTE MAX_TITLE_LEN DUP(?)
SYS_EVENT_RECORD ENDS

FILE_EVENT_RECORD STRUCT
    magic                   DWORD ?
    sessionId               DWORD ?
    workspaceId             DWORD ?
    actionType              DWORD ?
    dateKey                 DWORD ?
    year                    WORD ?
    month                   WORD ?
    day                     WORD ?
    hour                    WORD ?
    minute                  WORD ?
    second                  WORD ?
    fileName                BYTE MAX_TITLE_LEN DUP(?)
    folderPath              BYTE MAX_PATH_LEN DUP(?)
    fullPath                BYTE MAX_PATH_LEN DUP(?)
FILE_EVENT_RECORD ENDS

WORKSPACE_RECORD STRUCT
    magic                   DWORD ?
    workspaceId             DWORD ?
    isActiveRecord          DWORD ?
    createdDateKey          DWORD ?
    workspaceName           BYTE MAX_NAME_LEN DUP(?)
    projectFolder           BYTE MAX_PATH_LEN DUP(?)
    fileCount               DWORD ?
    registeredFiles         BYTE (MAX_WS_FILES * MAX_PATH_LEN) DUP(?)
    appCount                DWORD ?
    registeredApps          BYTE (MAX_WS_APPS * MAX_PATH_LEN) DUP(?)
WORKSPACE_RECORD ENDS

LIVE_STATUS_RECORD STRUCT
    magic                   DWORD ?
    monitorPid              DWORD ?
    monitoringState         DWORD ?
    currentSessionId        DWORD ?
    isCurrentlyIdle         DWORD ?
    currentIdleSec          DWORD ?
    sessionActiveSec        DWORD ?
    sessionIdleSec          DWORD ?
    currentAppDurationSec   DWORD ?
    heartbeatDateKey        DWORD ?
    heartbeatTimeKey        DWORD ?
    currentAppName          BYTE MAX_NAME_LEN DUP(?)
    currentExeName          BYTE MAX_NAME_LEN DUP(?)
    currentExePath          BYTE MAX_PATH_LEN DUP(?)
    currentWindowTitle      BYTE MAX_TITLE_LEN DUP(?)
    currentProjectPath      BYTE MAX_PATH_LEN DUP(?)
LIVE_STATUS_RECORD ENDS

APP_STAT_ENTRY STRUCT
    totalActiveSec          DWORD ?
    switchCount             DWORD ?
    lastUsedDateKey         DWORD ?
    appName                 BYTE MAX_NAME_LEN DUP(?)
    exeName                 BYTE MAX_NAME_LEN DUP(?)
    exePath                 BYTE MAX_PATH_LEN DUP(?)
APP_STAT_ENTRY ENDS

RESTORE_ITEM STRUCT
    itemType                DWORD ?
    isAvailable             DWORD ?
    isSelected              DWORD ?
    launchSuccess           DWORD ?
    durationSec             DWORD ?
    hour                    WORD ?
    minute                  WORD ?
    appName                 BYTE MAX_NAME_LEN DUP(?)
    displayLabel            BYTE MAX_TITLE_LEN DUP(?)
    exePath                 BYTE MAX_PATH_LEN DUP(?)
    targetPath              BYTE MAX_PATH_LEN DUP(?)
RESTORE_ITEM ENDS
