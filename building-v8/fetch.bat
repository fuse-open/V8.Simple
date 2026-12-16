@echo off
setlocal
cd /d "%~dp0"
set /p V8_VERSION=<V8_VERSION
set DEPOT_TOOLS_WIN_TOOLCHAIN=0
where git >nul 2>nul || (echo Git is required. & exit /b 1)
where gclient >nul 2>nul || (echo Add depot_tools to PATH. & exit /b 1)
where cipd >nul 2>nul || (echo Add depot_tools to PATH. & exit /b 1)
cipd install gn/gn/windows-amd64 git_revision:595e3be7c8381d4eeefce62a63ec12bae9ce5140 -root "%CD%" || exit /b 1

if not exist v8-new\.git (
  git clone --depth 1 --branch %V8_VERSION% https://chromium.googlesource.com/v8/v8.git v8-new || exit /b 1
)
git -C v8-new fetch --depth 1 origin refs/tags/%V8_VERSION%:refs/tags/%V8_VERSION% || exit /b 1
git -C v8-new checkout --detach refs/tags/%V8_VERSION% || exit /b 1
gclient config --name v8-new https://chromium.googlesource.com/v8/v8.git || exit /b 1
gclient sync --ignore-dep-type=cipd --nohooks --no-history --revision v8-new@%V8_VERSION% || exit /b 1
git -C v8-new apply --reverse --check "%CD%\v8-8.9-common.patch" >nul 2>nul
if errorlevel 1 git -C v8-new apply "%CD%\v8-8.9-common.patch" || exit /b 1
git -C v8-new\build apply --reverse --check "%CD%\v8-8.9-windows-vs2022.patch" >nul 2>nul
if errorlevel 1 git -C v8-new\build apply "%CD%\v8-8.9-windows-vs2022.patch" || exit /b 1
echo V8 %V8_VERSION% source is ready.
