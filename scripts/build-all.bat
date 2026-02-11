@echo off
setlocal

echo ========================================
echo Terminal Talk - Full Build
echo ========================================
echo.

:: Run compilation
call "%~dp0compile.bat"
if errorlevel 1 (
    echo Build failed at compilation step
    exit /b 1
)

echo.
echo ========================================
echo Full build completed successfully!
echo ========================================
echo.
echo Outputs:
echo   - build\TerminalTalk.exe
echo.
echo Next steps:
echo   1. Test the application
echo   2. Create GitHub release
echo.

exit /b 0
