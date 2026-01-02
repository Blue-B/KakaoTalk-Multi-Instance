@echo off
cd /d "%~dp0"
powershell -Command "Start-Process powershell -ArgumentList '-ExecutionPolicy Bypass -File \"%~dp0kakao_multi.ps1\"' -Verb RunAs"
