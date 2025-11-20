@echo off
echo ========================================
echo A2 Computer Systems - Installer Creator
echo ========================================
echo.
echo This script will help you create an installer using Inno Setup.
echo.
echo Step 1: Make sure you have built the application:
echo   flutter build windows
echo.
echo Step 2: Install Inno Setup (if not already installed):
echo   Download from: https://jrsoftware.org/isinfo.php
echo.
echo Step 3: Open installer.iss in Inno Setup Compiler
echo   - Right-click installer.iss
echo   - Select "Compile Script"
echo   - The installer will be created in the "installer" folder
echo.
echo OR run this command in Inno Setup Compiler:
echo   iscc installer.iss
echo.
pause

