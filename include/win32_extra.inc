; REWORK - include\win32_extra.inc

MAX_PATH_LEN                        = 260
MAX_TITLE_LEN                       = 128
MAX_NAME_LEN                        = 64

PROCESS_QUERY_LIMITED_INFORMATION   = 00001000h

SW_HIDE                             = 0
SW_SHOWNORMAL                       = 1

CTRL_CLOSE_EVENT                    = 2
CTRL_LOGOFF_EVENT                   = 5
CTRL_SHUTDOWN_EVENT                 = 6

INVALID_FILE_ATTRIBUTES             = 0FFFFFFFFh
MOVEFILE_REPLACE_EXISTING           = 00000001h
MOVEFILE_WRITE_THROUGH              = 00000008h

FILE_ACTION_ADDED                   = 1
FILE_ACTION_REMOVED                 = 2
FILE_ACTION_MODIFIED                = 3
FILE_ACTION_RENAMED_OLD_NAME        = 4
FILE_ACTION_RENAMED_NEW_NAME        = 5

ERROR_ALREADY_EXISTS                = 183
SYNCHRONIZE_ACCESS                  = 00100000h
CP_OEM_437                          = 437

HKEY_CURRENT_USER                   = 80000001h
KEY_SET_VALUE                       = 00000002h
REG_SZ                              = 1

LASTINPUTINFO STRUCT
    cbSize              DWORD ?
    dwTime              DWORD ?
LASTINPUTINFO ENDS

WIN32_FIND_DATAA STRUCT
    dwFileAttributes    DWORD ?
    ftCreationTime      FILETIME <>
    ftLastAccessTime    FILETIME <>
    ftLastWriteTime     FILETIME <>
    nFileSizeHigh       DWORD ?
    nFileSizeLow        DWORD ?
    dwReserved0         DWORD ?
    dwReserved1         DWORD ?
    cFileName           BYTE MAX_PATH_LEN DUP(?)
    cAlternateFileName  BYTE 14 DUP(?)
    wAlignPad           WORD ?
WIN32_FIND_DATAA ENDS

GetForegroundWindow PROTO
GetWindowTextA PROTO, hWnd:DWORD, lpString:PTR BYTE, nMaxCount:DWORD
GetWindowThreadProcessId PROTO, hWnd:DWORD, lpdwProcessId:PTR DWORD
OpenProcess PROTO, dwDesiredAccess:DWORD, bInheritHandle:DWORD, dwProcessId:DWORD
QueryFullProcessImageNameA PROTO, hProcess:DWORD, dwFlags:DWORD, lpExeName:PTR BYTE, lpdwSize:PTR DWORD

GetLastInputInfo PROTO, plii:PTR LASTINPUTINFO
GetTickCount64 PROTO
GetCurrentProcessId PROTO
SetConsoleCtrlHandler PROTO, HandlerRoutine:DWORD, AddFlag:DWORD
SetConsoleOutputCP PROTO, wCodePageID:DWORD
FillConsoleOutputCharacterA PROTO, hConsoleOutput:DWORD, cCharacter:DWORD, nLength:DWORD, dwWriteCoord:DWORD, lpNumberOfCharsWritten:PTR DWORD
FillConsoleOutputAttribute PROTO, hConsoleOutput:DWORD, wAttribute:DWORD, nLength:DWORD, dwWriteCoord:DWORD, lpNumberOfAttrsWritten:PTR DWORD

GetModuleFileNameA PROTO, hModule:DWORD, lpFilename:PTR BYTE, nSize:DWORD
SetCurrentDirectoryA PROTO, lpPathName:PTR BYTE
CreateDirectoryA PROTO, lpPathName:PTR BYTE, lpSecurityAttributes:DWORD
GetFileAttributesA PROTO, lpFileName:PTR BYTE
CopyFileA PROTO, lpExistingFileName:PTR BYTE, lpNewFileName:PTR BYTE, bFailIfExists:DWORD
MoveFileExA PROTO, lpExistingFileName:PTR BYTE, lpNewFileName:PTR BYTE, dwFlags:DWORD
DeleteFileA PROTO, lpFileName:PTR BYTE
FlushFileBuffers PROTO, hFile:DWORD
FindFirstFileA PROTO, lpFileName:PTR BYTE, lpFindFileData:PTR WIN32_FIND_DATAA
FindNextFileA PROTO, hFindFile:DWORD, lpFindFileData:PTR WIN32_FIND_DATAA
FindClose PROTO, hFindFile:DWORD

CreateMutexA PROTO, lpMutexAttributes:DWORD, bInitialOwner:DWORD, lpName:PTR BYTE
OpenMutexA PROTO, dwDesiredAccess:DWORD, bInheritHandle:DWORD, lpName:PTR BYTE
GetEnvironmentVariableA PROTO, lpName:PTR BYTE, lpBuffer:PTR BYTE, nSize:DWORD
ShellExecuteA PROTO, hwnd:DWORD, lpOperation:PTR BYTE, lpFile:PTR BYTE, lpParameters:PTR BYTE, lpDirectory:PTR BYTE, nShowCmd:DWORD

RegOpenKeyExA PROTO, hKey:DWORD, lpSubKey:PTR BYTE, ulOptions:DWORD, samDesired:DWORD, phkResult:PTR DWORD
RegSetValueExA PROTO, hKey:DWORD, lpValueName:PTR BYTE, Reserved:DWORD, dwType:DWORD, lpData:PTR BYTE, cbData:DWORD
RegDeleteValueA PROTO, hKey:DWORD, lpValueName:PTR BYTE
RegCloseKey PROTO, hKey:DWORD
