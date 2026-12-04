@echo off
setlocal

rem See COMPONENT_NOTICES.md for copyright information.
rem SPDX-License-Identifier: GPL-3.0-only
rem Forward packaging arguments and return the packaging script's exit code.
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%~dp0make_release_zip.ps1" %*
exit /b %errorlevel%
