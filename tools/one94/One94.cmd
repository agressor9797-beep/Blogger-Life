@echo off
setlocal
pushd "%~dp0" || exit /b 1
if not exist "BloggerLife.exe" goto missing
if not exist "BloggerLife.pck" goto missing
if not exist "One94.zip" goto missing
start "" ".\BloggerLife.exe" --main-pack "%~dp0One94.zip"
popd
exit /b
:missing
echo Copy One94.cmd and One94.zip into the original BloggerLife folder from Windows release 93.
pause
popd
exit /b 1
