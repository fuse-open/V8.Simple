@echo off
setlocal
cd /d "%~dp0"
set DEPOT_TOOLS_WIN_TOOLCHAIN=0
set "ARCH=%~1"
if "%ARCH%"=="" set "ARCH=x64"
if /I not "%ARCH%"=="x64" if /I not "%ARCH%"=="x86" (echo Usage: win-gn.bat [x64^|x86] & exit /b 2)
set "CONFIG=%~2"
if "%CONFIG%"=="" set "CONFIG=release"
if /I not "%CONFIG%"=="release" if /I not "%CONFIG%"=="debug" (echo Usage: win-gn.bat [x64^|x86] [release^|debug] & exit /b 2)
set "IS_DEBUG=false"
if /I "%CONFIG%"=="debug" set "IS_DEBUG=true"
if not exist v8-new\BUILD.gn (echo Run building-v8\fetch.bat first. & exit /b 1)
if not exist gn.exe (echo Run building-v8\fetch.bat to install the pinned GN. & exit /b 1)
where ninja >nul 2>nul || (echo Ninja is required on PATH. & exit /b 1)

gn.exe gen "v8-new\out.gn\%ARCH%.%CONFIG%" --root="%CD%\v8-new" --args="target_cpu=\"%ARCH%\" is_debug=%IS_DEBUG% is_component_build=false is_clang=false v8_monolithic=true v8_use_external_startup_data=false v8_enable_i18n_support=false treat_warnings_as_errors=false" || exit /b 1
ninja -C "v8-new\out.gn\%ARCH%.%CONFIG%" v8_monolith || exit /b 1
if not exist "v8-new\out.gn\%ARCH%.%CONFIG%\obj\v8_monolith.lib" (echo V8 archive was not produced. & exit /b 1)
echo Built v8-new\out.gn\%ARCH%.%CONFIG%\obj\v8_monolith.lib
