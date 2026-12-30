@echo off
rem Builds leonida-hose.asi and runs its test. Needs Visual Studio Build Tools.
setlocal
cd /d "%~dp0"
for /f "delims=" %%i in ('"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" -products * -latest -property installationPath') do call "%%i\VC\Auxiliary\Build\vcvars64.bat" >nul
if not exist out mkdir out
cl /nologo /std:c11 /O2 /MT /W4 /D_CRT_SECURE_NO_WARNINGS /LD src\leonida-hose.c /Fo:out\ /Fe:out\leonida-hose.asi /link /Brepro || exit /b 1
cl /nologo /std:c11 /W3 /D_CRT_SECURE_NO_WARNINGS src\test.c /Fo:out\ /Fe:out\test.exe || exit /b 1
out\test.exe out\leonida-hose.asi
