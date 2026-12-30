@echo off
cd /d "%~dp0"
start "" "%~dp0ShiftEnd.exe" --rendering-method mobile --gpu-index 1 --resolution 1280x720 --disable-vsync -- --performance
