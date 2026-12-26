@echo off
setlocal EnableDelayedExpansion

cd /d "%~dp0"

taskkill /f /im rework_monitor.exe >nul 2>nul

if not exist "build" mkdir "build"
if not exist "data" mkdir "data"
if not exist "data\backup" mkdir "data\backup"

set "IRVINE_DIR=C:\Irvine"
if not exist "%IRVINE_DIR%\Irvine32.inc" (
    echo [ERROR] Irvine32 library not found at %IRVINE_DIR%.
    exit /b 1
)

set "MSVC_BIN="
for %%R in (
    "C:\Program Files\Microsoft Visual Studio\18\Community\VC\Tools\MSVC"
    "C:\Program Files\Microsoft Visual Studio\18\Professional\VC\Tools\MSVC"
    "C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Tools\MSVC"
    "C:\Program Files\Microsoft Visual Studio\18\BuildTools\VC\Tools\MSVC"
    "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Tools\MSVC"
    "C:\Program Files\Microsoft Visual Studio\2022\Professional\VC\Tools\MSVC"
    "C:\Program Files\Microsoft Visual Studio\2022\Enterprise\VC\Tools\MSVC"
    "C:\Program Files\Microsoft Visual Studio\2022\BuildTools\VC\Tools\MSVC"
    "C:\Program Files (x86)\Microsoft Visual Studio\2019\Community\VC\Tools\MSVC"
    "C:\Program Files (x86)\Microsoft Visual Studio\2019\BuildTools\VC\Tools\MSVC"
) do (
    if exist %%R (
        for /f "delims=" %%V in ('dir /b /on %%R 2^>nul') do (
            if exist "%%~R\%%V\bin\Hostx64\x86\ml.exe" (
                set "MSVC_BIN=%%~R\%%V\bin\Hostx64\x86"
            ) else if exist "%%~R\%%V\bin\Hostx86\x86\ml.exe" (
                set "MSVC_BIN=%%~R\%%V\bin\Hostx86\x86"
            )
        )
    )
)

if "%MSVC_BIN%"=="" (
    where ml.exe >nul 2>nul
    if errorlevel 1 (
        echo [ERROR] Could not locate MASM ^(ml.exe^).
        exit /b 1
    )
    set "ML_EXE=ml.exe"
    set "LINK_EXE=link.exe"
) else (
    set "PATH=%MSVC_BIN%;%PATH%"
    set "ML_EXE=%MSVC_BIN%\ml.exe"
    set "LINK_EXE=%MSVC_BIN%\link.exe"
)

set "WINSDK_UM="
set "KITS_ROOT=C:\Program Files (x86)\Windows Kits\10\Lib"
if exist "%KITS_ROOT%" (
    for /f "delims=" %%K in ('dir /b /on "%KITS_ROOT%\10.*" 2^>nul') do (
        if exist "%KITS_ROOT%\%%K\um\x86\shell32.lib" (
            set "WINSDK_UM=%KITS_ROOT%\%%K\um\x86"
        )
    )
)

if "%WINSDK_UM%"=="" (
    echo [ERROR] Windows 10/11 SDK x86 libraries ^(um\x86^) not found.
    exit /b 1
)

echo ============================================================
echo  REWORK Build System (x86 MASM + Irvine32 + Win32 API)
echo ============================================================

echo [1/2] Building Dashboard ^(rework.exe^)...
"%ML_EXE%" /c /coff /nologo /I"%IRVINE_DIR%" /I"include" /I"src" /Fo"build\dashboard_main.obj" "src\dashboard_main.asm"
if errorlevel 1 exit /b 1

"%LINK_EXE%" /NOLOGO /SUBSYSTEM:CONSOLE /INCREMENTAL:NO /STACK:1048576,65536 /LIBPATH:"%IRVINE_DIR%" /LIBPATH:"%WINSDK_UM%" ^
    "build\dashboard_main.obj" Irvine32.lib kernel32.lib user32.lib shell32.lib advapi32.lib /OUT:"rework.exe"
if errorlevel 1 exit /b 1
echo [OK] Built rework.exe

echo [2/2] Building Background Engine ^(rework_monitor.exe^)...
"%ML_EXE%" /c /coff /nologo /I"%IRVINE_DIR%" /I"include" /I"src" /Fo"build\monitor_main.obj" "src\monitor_main.asm"
if errorlevel 1 exit /b 1

"%LINK_EXE%" /NOLOGO /SUBSYSTEM:WINDOWS /INCREMENTAL:NO /STACK:1048576,65536 /LIBPATH:"%IRVINE_DIR%" /LIBPATH:"%WINSDK_UM%" ^
    "build\monitor_main.obj" Irvine32.lib kernel32.lib user32.lib shell32.lib advapi32.lib /OUT:"rework_monitor.exe"
if errorlevel 1 exit /b 1
echo [OK] Built rework_monitor.exe

rmdir /s /q "build" >nul 2>nul
del /q "*.ilk" "*.pdb" >nul 2>nul

echo [SUCCESS] Clean build complete.
exit /b 0
