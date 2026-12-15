@echo off
setlocal DisableDelayedExpansion
set "KAKAO_MULTI_OPTION="
if not "%~2"=="" goto usage
if /I "%~1"=="--scan-only" set "KAKAO_MULTI_OPTION= -ScanOnly"
if not "%~1"=="" if not defined KAKAO_MULTI_OPTION goto usage
set "KAKAO_MULTI_SCRIPT=%~dp0kakao_multi.ps1"
powershell -NoProfile -Command "Start-Process powershell -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -File ' + [char]34 + $env:KAKAO_MULTI_SCRIPT + [char]34 + $env:KAKAO_MULTI_OPTION) -Verb RunAs"
exit /b %errorlevel%

:usage
echo Usage: kakao_multi.bat [--scan-only]
exit /b 2
