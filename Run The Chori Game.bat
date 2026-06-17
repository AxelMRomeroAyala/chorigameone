@echo off
setlocal
cd /d "%~dp0"
"C:\Users\axelr\Godot\Godot_v4.6.3-stable_win64_console.exe" --path . --rendering-driver opengl3
if errorlevel 1 (
	echo.
	echo Godot exited with an error. Press any key to close this window.
	pause >nul
)
