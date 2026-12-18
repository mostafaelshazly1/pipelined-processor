@echo off
cd /d "%~dp0"
set "VSIM=C:\intelFPGA_lite\16.1\modelsim_ase\win32aloem\vsim.exe"
if not exist "%VSIM%" set "VSIM=vsim.exe"
python --version || (echo Python 3 must be on PATH & pause & exit /b 1)
"%VSIM%" -gui -do "do sim/ta/Memory.do"
if errorlevel 1 pause
