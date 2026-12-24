# install-daily9.ps1 — WorkBuddy 每天 9 点签到 + 领旅行积分 + 派猫（Windows 定制安装器）
#
# 与原版 install-windows.ps1 的区别：
#   原版创建两个任务（00:05 签到 + 01/05/09/13/17/21 六次轮询），用于把断签风险降到最低；
#   本定制版按用户需求只创建【一个】每天 09:00 的任务，跑 signin.py silent。
#   silent = 签到 + 成长中心全套（旅行礼物领取/派猫、任务领奖、补登、连登兑换、盲盒），结果写 signin.log。
#
# 旅行时序（为什么每天 9 点一次就够）：
#   signin.py 每轮 growth 先看 /buddy/travel/status——
#     state=arrived  -> 先领礼物（claim），领成功才置 idle 并派新猫（depart）；
#     state=traveling -> 还在路上，什么都不做；
#     state=idle+当日名额用完 -> 不派。
#   每天 9 点跑一次：今天 9 点派猫，下午猫回来变 arrived，明早 9 点脚本先领昨天积分、
#   再派今天的猫。正好满足"一天只派一次、第二天领前一天积分"。
#
# 用法（PowerShell，全路径）：
#   powershell -ExecutionPolicy Bypass -File "<skill>/scripts/install-daily9.ps1"
# 卸载：
#   Unregister-ScheduledTask -TaskName "WorkBuddyDaily9" -Confirm:$false
#
# 本机适配说明：signin.py 已打补丁，运行时探测会优先找
#   %LOCALAPPDATA%\Programs\WorkBuddy\versions\<ver>\WorkBuddy-app.exe 真主程序
#   （根目录的 WorkBuddy.exe 只是启动器 stub，跑不了凭据助手）。若升级覆盖脚本，
#   需按 SKILL.md「本机适配记录」重新打补丁，否则会报 HELPER_PROTOCOL。

$ErrorActionPreference = "Stop"

# 一般不用改；自动探测失败时手动填这两个
$ManualPythonw = ""
$ManualSignin  = ""
# ==============================

function Find-Pythonw {
    $c = (Get-Command pythonw -ErrorAction SilentlyContinue).Source
    if ($c -and (Test-Path $c)) { return $c }
    $py = (Get-Command python -ErrorAction SilentlyContinue).Source
    if ($py) {
        $c = Join-Path (Split-Path $py) "pythonw.exe"
        if (Test-Path $c) { return $c }
    }
    foreach ($pat in @(
        "C:\Python3*\pythonw.exe",
        "$env:LOCALAPPDATA\Programs\Python\Python3*\pythonw.exe",
        "C:\Program Files\Python3*\pythonw.exe",
        "$env:USERPROFILE\.workbuddy\binaries\python\versions\*\pythonw.exe"
    )) {
        $hit = Get-ChildItem $pat -ErrorAction SilentlyContinue |
               Sort-Object FullName -Descending | Select-Object -First 1
        if ($hit) { return $hit.FullName }
    }
    $launcher = Join-Path $env:SystemRoot "py.exe"
    if (Test-Path $launcher) {
        try {
            $exe = (& $launcher -3 -c "import sys;print(sys.executable)" 2>$null | Select-Object -Last 1)
            if ($exe) {
                $c = Join-Path (Split-Path $exe.Trim()) "pythonw.exe"
                if (Test-Path $c) { return $c }
            }
        } catch { }
    }
    return $null
}

Write-Host ""
Write-Host "WorkBuddy 每天 9 点自动签到 · 定制安装" -ForegroundColor Cyan
Write-Host ("-" * 46) -ForegroundColor DarkGray

# --- 1. 定位 pythonw.exe ---
Write-Host "[1/3] 定位 pythonw.exe ..." -NoNewline
$pythonw = $ManualPythonw
if (-not $pythonw -or -not (Test-Path $pythonw)) { $pythonw = Find-Pythonw }
if (-not $pythonw -or -not (Test-Path $pythonw)) {
    Write-Host " 失败" -ForegroundColor Red
    Write-Host "没找到 pythonw.exe。请安装 Python 3，或把脚本顶部 `$ManualPythonw 填成完整路径。" -ForegroundColor Yellow
    exit 1
}
Write-Host " $pythonw" -ForegroundColor Green

# --- 2. 定位 signin.py ---
Write-Host "[2/3] 定位 signin.py ..." -NoNewline
$signin = $ManualSignin
if (-not $signin -or -not (Test-Path $signin)) {
    if ($PSScriptRoot) { $signin = Join-Path $PSScriptRoot "signin.py" }
}
if (-not $signin -or -not (Test-Path $signin)) { $signin = Join-Path (Get-Location) "signin.py" }
if (-not $signin -or -not (Test-Path $signin)) {
    Write-Host " 失败" -ForegroundColor Red
    Write-Host "没找到 signin.py。请把本脚本和 signin.py 放在同一目录后重跑。" -ForegroundColor Yellow
    exit 1
}
$signin = (Resolve-Path $signin).Path
Write-Host " $signin" -ForegroundColor Green

# --- 3. 创建每天 09:00 的单个任务 ---
Write-Host "[3/3] 创建定时任务 ..." -NoNewline
try {
    $principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive
    $act = New-ScheduledTaskAction -Execute $pythonw -Argument "`"$signin`" silent"
    $tri = New-ScheduledTaskTrigger -Daily -At "09:00"
    $set = New-ScheduledTaskSettingsSet -StartWhenAvailable `
            -DontStopIfGoingOnBatteries -AllowStartIfOnBatteries `
            -ExecutionTimeLimit (New-TimeSpan -Minutes 15)
    Register-ScheduledTask -TaskName "WorkBuddyDaily9" `
        -Action $act -Trigger $tri -Settings $set -Principal $principal `
        -Description "WorkBuddy daily 09:00 signin + travel rewards + buddy depart (silent)" -Force | Out-Null
} catch {
    Write-Host " 失败" -ForegroundColor Red
    Write-Host "错误信息：$($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
Write-Host " 完成" -ForegroundColor Green

# --- 收尾汇报 ---
Write-Host ""
$t = Get-ScheduledTask -TaskName "WorkBuddyDaily9"
$i = Get-ScheduledTaskInfo -TaskName "WorkBuddyDaily9"
Write-Host ("任务：WorkBuddyDaily9   状态：{0}   每天 09:00" -f $t.State) -ForegroundColor Green
Write-Host ("下次运行：{0}" -f $i.NextRunTime) -ForegroundColor DarkGray
Write-Host ""
$logFile = Join-Path (Split-Path $signin) "signin.log"
Write-Host "日志：$logFile" -ForegroundColor Cyan
Write-Host "手动触发一次验证：  Start-ScheduledTask -TaskName 'WorkBuddyDaily9'" -ForegroundColor DarkGray
Write-Host "查看结果：          Get-Content '$logFile' -Tail 3" -ForegroundColor DarkGray
Write-Host "卸载：              Unregister-ScheduledTask -TaskName 'WorkBuddyDaily9' -Confirm:`$false" -ForegroundColor DarkGray
Write-Host ""
