@echo off
rem ===========================================================================
rem File: build.bat
rem Project: SerpentASM
rem Description: Compiles and links SerpentASM on Windows.
rem Usage: build.bat [debug]
rem ===========================================================================

setlocal EnableDelayedExpansion

rem Add MinGW GCC compiler path to local environment PATH
set "PATH=C:\Qt\Tools\mingw1310_64\bin;%PATH%"

rem Ensure build folder exists
if not exist "%~dp0..\build" (
    mkdir "%~dp0..\build"
)

set "DEBUG_ARG="
if /i "%~1"=="debug" (
    set "DEBUG_ARG=-dDEBUG"
    echo [SerpentASM] Building in DEBUG mode...
) else (
    echo [SerpentASM] Building in RELEASE mode...
)

echo [SerpentASM] Assembling src/main.asm...
nasm -f win64 %DEBUG_ARG% "%~dp0..\src\main.asm" -o "%~dp0..\build\main.obj"
if %errorlevel% neq 0 (
    echo [SerpentASM] Error: Assembly failed.
    exit /b %errorlevel%
)

echo [SerpentASM] Compiling resources...
windres "%~dp0..\src\resources.rc" -O coff -o "%~dp0..\build\resources.obj"
if %errorlevel% neq 0 (
    echo [SerpentASM] Warning: Resource compilation failed. Building without custom icon...
    set "RES_OBJ="
) else (
    set "RES_OBJ="%~dp0..\build\resources.obj""
)

echo [SerpentASM] Linking build/main.obj to SerpentASM.exe...
gcc "%~dp0..\build\main.obj" !RES_OBJ! -o "%~dp0..\SerpentASM.exe" -lkernel32 -luser32 -lgdi32 -lwinmm -ladvapi32 -ldwmapi
if %errorlevel% neq 0 (
    echo [SerpentASM] Error: Linking failed.
    exit /b %errorlevel%
)

echo [SerpentASM] Build successful: SerpentASM.exe
exit /b 0
