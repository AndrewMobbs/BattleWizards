@echo off
rem Gets the latest version of the game, prepares it and starts it.
rem "play.cmd --debug" starts it with what is only there for testing.
setlocal
cd /d "%~dp0"
set "ENGINE=Godot_v4.8-stable_win64_console.exe"
set "LOG=%TEMP%\battle-wizards-import.log"
where %ENGINE% >nul 2>nul
if errorlevel 1 (
  echo Godot 4.8 was not found. Install it, or edit ENGINE in play.cmd.
  pause
  exit /b 1
)
rem In one block, so that an update to this file cannot upset it while it runs.
(
  echo Getting the latest version...
  rem Godot sometimes rewrites its project file, which would stop the update.
  git diff --quiet -- game/project.godot
  if errorlevel 1 git stash push --quiet -m "Set aside by play.cmd" -- game/project.godot
  rem The stable branch only has versions that passed every check on GitHub.
  git fetch --quiet origin stable && git merge --ff-only --quiet FETCH_HEAD
  if errorlevel 1 echo Could not update, so this is the version you already have.
  git log -1 --date=short --format="%%ad, %%h" >game\version.txt
  echo Preparing the game...
  %ENGINE% --headless --path game --import >"%LOG%" 2>&1
  if errorlevel 1 echo Preparing reported a problem. See "%LOG%"
  echo Starting...
  %ENGINE% --path game -- %*
  exit /b
)
