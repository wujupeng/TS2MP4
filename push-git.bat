@echo off
setlocal
set REPO_DIR=%~dp0
cd /d "%REPO_DIR%"
set GIT_EXE=git
"%GIT_EXE%" --version >nul 2>&1 || set GIT_EXE=C:\Program Files\Git\bin\git.exe
"%GIT_EXE%" --version >nul 2>&1 || set GIT_EXE=C:\Program Files (x86)\Git\bin\git.exe
"%GIT_EXE%" --version >nul 2>&1 || (
  echo 未检测到 Git，请安装后再运行
  exit /b 1
)
echo 使用 Git: "%GIT_EXE%"
"%GIT_EXE%" config --global credential.helper manager
if not exist ".git" (
  "%GIT_EXE%" init
  "%GIT_EXE%" branch -M main
  "%GIT_EXE%" remote remove origin >nul 2>&1
  "%GIT_EXE%" remote add origin https://github.com/wujupeng/TS2MP4.git
)
"%GIT_EXE%" remote | findstr /i "^origin$" >nul && (
  "%GIT_EXE%" fetch origin
  "%GIT_EXE%" rebase origin/main || "%GIT_EXE%" merge --ff-only origin/main
)
set MSG=%*
if "%MSG%"=="" (
  set /p MSG=请输入提交说明：
)
"%GIT_EXE%" add -A
"%GIT_EXE%" commit -m "%MSG%" || echo 无更改需要提交
echo 开始推送到 origin/main
"%GIT_EXE%" push -u origin main
if errorlevel 1 (
  echo 推送失败，请检查冲突或网络设置
  exit /b 1
)
echo 推送完成
endlocal
