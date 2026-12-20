@echo off
setlocal
cd /d "%~dp0"
set /p V8_VERSION=<V8_VERSION
set DEPOT_TOOLS_WIN_TOOLCHAIN=0
where git >nul 2>nul || (echo Git is required. & exit /b 1)
where gclient >nul 2>nul || (echo Add depot_tools to PATH. & exit /b 1)

if not exist v8-15\.git (
  git clone --depth 1 --branch %V8_VERSION% https://chromium.googlesource.com/v8/v8.git v8-15 || exit /b 1
)
for /f %%i in ('git -C v8-15 status --porcelain') do (
  echo v8-15 has local changes; preserve or remove them before updating.
  exit /b 1
)
git -C v8-15 fetch --depth 1 origin refs/tags/%V8_VERSION%:refs/tags/%V8_VERSION% || exit /b 1
git -C v8-15 checkout --detach refs/tags/%V8_VERSION% || exit /b 1
gclient config --name v8-15 https://chromium.googlesource.com/v8/v8.git || exit /b 1
gclient sync --no-history --revision v8-15@%V8_VERSION% || exit /b 1
echo V8 %V8_VERSION% source is ready in building-v8\v8-15.
