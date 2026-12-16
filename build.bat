@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"

echo ============================================
echo  CoreCycler build script
echo ============================================
echo.

rem ---- 1. Find Python 3.13 (installs it if missing) ----
set "PYOK="
for /f %%v in ('py -3.13 -c "print(12345)" 2^>nul') do set "PYOK=%%v"

if not "!PYOK!"=="12345" (
    echo Python 3.13 not found. Trying to install it...
    echo.

    rem First try the Python install manager (the newer "py" launcher)
    py install -y 3.13

    set "PYOK="
    for /f %%v in ('py -3.13 -c "print(12345)" 2^>nul') do set "PYOK=%%v"
)

if not "!PYOK!"=="12345" (
    rem Fall back to winget
    winget --version >nul 2>&1
    if not errorlevel 1 (
        echo.
        echo Trying winget instead...
        winget install --id Python.Python.3.13 -e --accept-package-agreements --accept-source-agreements

        set "PYOK="
        for /f %%v in ('py -3.13 -c "print(12345)" 2^>nul') do set "PYOK=%%v"
    )
)

if not "!PYOK!"=="12345" (
    echo.
    echo Could not find or install Python 3.13.
    echo If it was just installed, close this window and run build.bat again.
    echo Otherwise install Python 3.13 from https://www.python.org/downloads/
    echo and run this file again.
    pause
    exit /b 1
)

for /f "delims=" %%v in ('py -3.13 --version') do echo Using %%v
echo.

rem ---- 2. Create a clean virtual environment ----
if not exist "venv\Scripts\python.exe" (
    echo Creating virtual environment...
    py -3.13 -m venv venv
    if errorlevel 1 (
        echo Failed to create the virtual environment.
        pause
        exit /b 1
    )
)

if not exist "venv\Scripts\python.exe" (
    echo The virtual environment was not created correctly.
    pause
    exit /b 1
)

set "VPY=%~dp0venv\Scripts\python.exe"

rem ---- 3. Install dependencies ----
echo Upgrading pip...
"!VPY!" -m pip install --upgrade pip
if errorlevel 1 (
    echo pip upgrade failed.
    pause
    exit /b 1
)

echo.
echo Installing PyInstaller and PyQt6...
"!VPY!" -m pip install pyinstaller PyQt6
if errorlevel 1 (
    echo Failed to install PyInstaller / PyQt6.
    pause
    exit /b 1
)

if exist "requirements.txt" (
    echo.
    echo Installing packages from requirements.txt...
    "!VPY!" -m pip install -r requirements.txt
    if errorlevel 1 (
        echo Failed to install requirements.txt packages.
        pause
        exit /b 1
    )
)

rem ---- 4. Build the exe ----
echo.
echo Building CoreCycler.exe...
"!VPY!" -m PyInstaller -F -w --clean --noconfirm --add-data "icon.ico;." --icon=icon.ico -n CoreCycler main.py
if errorlevel 1 (
    echo.
    echo Build failed. Scroll up to see the error.
    pause
    exit /b 1
)

rem ---- 5. Copy the app's folders/files next to the exe ----
echo.
echo Copying app folders and files into dist...

for %%D in (configs helpers test_programs tools) do (
    if exist "%~dp0%%D\" (
        robocopy "%~dp0%%D" "%~dp0dist\%%D" /E /NFL /NDL /NJH /NJS /NP
        if errorlevel 8 (
            echo Failed to copy folder %%D into dist.
            pause
            exit /b 1
        )
    ) else (
        echo WARNING: folder %%D was not found, skipped.
    )
)

for %%F in ("config.ini" "EndOfLife*" "LICENSE*" "readme.txt" "Run CoreCycler.bat" "script-corecycler.ps1") do (
    if exist "%~dp0%%~F" (
        copy /y "%~dp0%%~F" "%~dp0dist\" >nul
    ) else (
        echo WARNING: file %%~F was not found, skipped.
    )
)

echo.
echo ============================================
echo  Done! Your exe is at:
echo  %~dp0dist\CoreCycler.exe
echo ============================================
pause
endlocal
