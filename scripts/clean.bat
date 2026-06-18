@echo off
rem ===========================================================================
rem File: clean.bat
rem Project: SerpentASM
rem Description: Cleans temporary object files and final binary executables.
rem ===========================================================================

echo [SerpentASM] Cleaning build directories and target binaries...

if exist "%~dp0..\build" (
    del /q /s "%~dp0..\build\*" >nul 2>&1
    rmdir "%~dp0..\build" >nul 2>&1
)

if exist "%~dp0..\SerpentASM.exe" (
    del /q "%~dp0..\SerpentASM.exe" >nul 2>&1
)

echo [SerpentASM] Cleanup completed successfully.
exit /b 0
