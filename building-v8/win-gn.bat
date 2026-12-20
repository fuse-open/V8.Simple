@echo off
setlocal
cd /d "%~dp0"
set DEPOT_TOOLS_WIN_TOOLCHAIN=0
set "ARCH=%~1"
if "%ARCH%"=="" set "ARCH=x64"
if /I not "%ARCH%"=="x64" if /I not "%ARCH%"=="arm64" (echo Usage: win-gn.bat [x64^|arm64] & exit /b 2)
set "CONFIG=%~2"
if "%CONFIG%"=="" set "CONFIG=release"
if /I not "%CONFIG%"=="release" if /I not "%CONFIG%"=="debug" (echo Usage: win-gn.bat [x64^|arm64] [release^|debug] & exit /b 2)
set "IS_DEBUG=false"
if /I "%CONFIG%"=="debug" set "IS_DEBUG=true"
if not exist v8-15\BUILD.gn (echo Run building-v8\fetch.bat first. & exit /b 1)
where gn >nul 2>nul || (echo Add depot_tools to PATH. & exit /b 1)
where ninja >nul 2>nul || (echo Ninja is required on PATH. & exit /b 1)

pushd v8-15 || exit /b 1
gn gen "out.gn\%ARCH%.%CONFIG%" --args="target_os=\"win\" target_cpu=\"%ARCH%\" is_debug=%IS_DEBUG% is_component_build=false is_clang=true v8_monolithic=true v8_use_external_startup_data=false v8_enable_i18n_support=false v8_enable_temporal_support=false v8_enable_sandbox=false v8_generate_external_defines_header=true use_allocator_shim=false treat_warnings_as_errors=false"
if errorlevel 1 (popd & exit /b 1)
popd
if /I "%V8_GEN_ONLY%"=="true" exit /b 0
ninja -C "v8-15\out.gn\%ARCH%.%CONFIG%" v8_monolith || exit /b 1
if not exist "v8-15\out.gn\%ARCH%.%CONFIG%\obj\v8_monolith.lib" (echo V8 archive was not produced. & exit /b 1)
echo Built v8-15\out.gn\%ARCH%.%CONFIG%\obj\v8_monolith.lib
