@echo off
rem V8's v8_monolith target produces one static library.
call "%~dp0win-gn.bat" x64 %*
