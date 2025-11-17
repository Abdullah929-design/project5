@echo off
echo ========================================
echo Running UI Demo in Browser
echo ========================================
echo.

REM Try to find Flutter
set FLUTTER_CMD=flutter
where flutter >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    REM Try common Flutter installation paths
    if exist "D:\flutter_sdk\flutter\bin\flutter.bat" (
        set FLUTTER_CMD=D:\flutter_sdk\flutter\bin\flutter.bat
    ) else if exist "D:\flutter_new_sdk\flutter\bin\flutter.bat" (
        set FLUTTER_CMD=D:\flutter_new_sdk\flutter\bin\flutter.bat
    ) else if exist "C:\flutter\bin\flutter.bat" (
        set FLUTTER_CMD=C:\flutter\bin\flutter.bat
    ) else (
        echo ERROR: Flutter is not in your PATH and not found in common locations
        echo Please add Flutter to your PATH or run this from a Flutter-enabled terminal
        echo.
        echo You can also manually run:
        echo   flutter config --enable-web
        echo   flutter run -d chrome --target lib/main_demo.dart
        pause
        exit /b 1
    )
)

echo Enabling Flutter Web support...
%FLUTTER_CMD% config --enable-web

echo.
echo Starting the demo app in Chrome...
echo.
%FLUTTER_CMD% run -d chrome --target lib/main_demo.dart

pause
