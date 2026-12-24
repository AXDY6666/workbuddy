---
name: wb-credit-helper
description: 运行 WorkBuddy 每日签到与成长中心领奖（签到、领旅行礼物、派 Buddy 旅行、连登兑换、盲盒），或配置每天自动执行。典型说法：「签到」「领积分」「自动签到」「每天9点签到」「成长中心领奖」「派猫/派 Buddy」「看看今天领了多少」。仅适用于用户自己电脑上的 WorkBuddy 登录态。
---

# WorkBuddy 每日签到与成长中心领奖

本技能随插件附带单文件脚本 `scripts/signin.py`（仅 Python 标准库、无 pip 依赖）与计划任务安装器 `scripts/install-daily9.ps1`。**包内不含任何凭据、令牌或历史日志**；脚本只读取本机 WorkBuddy 登录态，给当前登录的账号领取积分。

## 一、安全边界（先确认）

- **一人一机一账号**：不得用它代跑他人账号或批量多账号；不得索取、传递、存储明文密码或验证码，也不得外发 `signin.log`。
- 若结果为 `NO_AUTH` / `NO_SESSION` / `AUTH_REJECTED`，**停止重试**，提示用户到 WorkBuddy 桌面端重新登录自己的账号后再试。
- 涉及注册系统计划任务、修改系统配置等高风险操作，先向用户说明并取得同意。

## 二、定位 Python（Windows）

命令一律用**完整路径**，不要用 PATH 里的 `python`（在部分机器上它指向 WindowsApps 占位符，不可运行）。优先使用 WorkBuddy 自带 Python：

```
%USERPROFILE%\.workbuddy\binaries\python\versions\<最高版本号>\python.exe
```

找不到时再试已安装的 `python` / `py`，并先验证它能执行 `import sys`。下文 `<PY>` 指该完整路径，`<SKILL>` 指本 SKILL.md 所在目录（使用完整路径）。

## 三、常用命令

| 命令 | 作用 |
|---|---|
| `<PY> "<SKILL>\scripts\signin.py" doctor` | 离线检查凭据格式，`AUTH_READY` 只代表格式可处理 |
| `<PY> "<SKILL>\scripts\signin.py" status` | 真实请求服务端，HTTP 200 且有 `today_checked_in` 才是认证通过的实证 |
| `<PY> "<SKILL>\scripts\signin.py" auto` | 立即执行一次（输出一行 JSON），适合前台验证 |
| `<PY> "<SKILL>\scripts\signin.py" silent` | 静默执行一次，结果追加写入 `scripts\signin.log`（定时任务推荐） |
| `<PY> "<SKILL>\scripts\signin.py" silent-poll` | 轮询模式：先查签到状态，未签才补，再跑成长中心 |
| `<PY> "<SKILL>\scripts\signin.py" claim` / `growth` / `all` | 只领签到 / 只跑成长中心 / 查状态+领取 |

`doctor` 与 `status` 两步都要做：**doctor 通过不等于认证通过**。日志 `scripts\signin.log` 一行一个 JSON，只追加、不轮转；取最后一行即本轮结果，删除日志不影响已领积分。

## 四、配置每天 9 点单次执行（推荐）

一天只跑一次即可覆盖签到 + 领旅行礼物 + 派猫，两种方案二选一：

**方案 A：WorkBuddy 定时自动化（无需管理员权限）**
新建自动化，RRULE 填 `FREQ=DAILY;BYHOUR=9;BYMINUTE=0`，提示词复制 `references/automation-prompt.txt`，把其中的 `<你的Windows用户名>` 与 `<版本号>` 替换为本机实际值。

**方案 B：Windows 计划任务 `WorkBuddyDaily9`（零 Token、无窗口）**
管理员身份运行（先取得用户同意）：

```
powershell -ExecutionPolicy Bypass -File "<SKILL>\scripts\install-daily9.ps1"
```

回读验证 `Get-ScheduledTask -TaskName "WorkBuddyDaily9" | Select-Object TaskName, State`，`State = Ready` 正常；结果看 `signin.log`。卸载：`Unregister-ScheduledTask -TaskName "WorkBuddyDaily9" -Confirm:$false`。原版 `install-windows.ps1` 会注册 00:05 + 六次轮询两个任务，通常不需要。

**派猫时序**：每轮 growth 先查旅行状态，`arrived` 先领到站礼物、领成功才 `idle → depart` 派新猫；`traveling` 跳过。因此「今天派猫、明天先领再派」由脚本内部保证，无需额外操作。

## 五、结果解读与汇报口径

交付时**不要原样贴 JSON**，按下表转述：

- `CLAIMED`：签到成功 → `今日 +N 积分，连签 N 天，累计 N。`
- `ALREADY`：今日已签过（幂等）→ 正常，不算失败，照常汇报。
- `GROWTH` / `growth` 字段：用一句话概括本轮成长中心动作（领旅行礼物、派 Buddy 去某地、连登兑换、盲盒等），不逐项罗列。
- `needs_attention = true`：必须说明 `result` 与原因，并给出对应处置建议。

退出码：`0` 成功（含今日已签、非签到季）；`1` 认证/网络/超时等可重试类；`2` 环境问题（无凭据、凭据损坏、未知命令、未捕获异常）。

| result | 含义与处置 |
|---|---|
| `CLAIMED` / `ALREADY` / `GROWTH` | 正常，按上面口径汇报 |
| `NO_AUTH` / `NO_SESSION` | 停止重试，提示桌面端重新登录；仍失败说明凭据不完整 |
| `AUTH_ERROR` | 先检查下方本机适配补丁是否仍在；`RUNTIME_NOT_FOUND` 可设 `WORKBUDDY_EXE` |
| `AUTH_REJECTED` | 服务端拒绝认证（401）：重新登录后重试一次，不要断言「token 过期」 |
| `FORBIDDEN` | 服务端拒绝操作（403）：连登档位未解锁属正常，不记为失败 |
| `INACTIVE` | 非签到活动期，如实告知，属正常，不重试 |
| `NETWORK` | 脚本内置退避重试；仍失败等下一次计划任务，最多手动重跑一次 |
| `TIMEOUT` | 已达本次时间预算，已领部分照常记录，剩余下次再领 |
| `ERROR` / `UNKNOWN` | 看 `signin.log` 原文；凭据不是合法 JSON 时重新登录客户端；接口改版则按第六节处理 |

同一操作连续失败两次即停止重试，报告现象，不要循环刷接口。

## 六、接口失效与 WorkBuddy 5.13.x 本机适配

签到接口来自客户端逆向，客户端/服务端升级后可能失效。上游修复见 `88lin/workbuddy-auto-signin`；更新 `scripts/signin.py` 前请备份当前文件，因为其中包含本机适配补丁。

**本机适配记录（WorkBuddy 5.13.2）**：根目录 `WorkBuddy.exe` 是启动器 stub，不支持 `ELECTRON_RUN_AS_NODE=1 -e <js>` 凭据助手协议；真正的 Electron 主体在 `%LOCALAPPDATA%\Programs\WorkBuddy\versions\<版本>\WorkBuddy-app.exe`。本插件附带的 `signin.py` 已包含 `_versioned_runtimes()` 版本化主程序探测补丁（`find_workbuddy_runtime()` 中 `candidates.extend(_versioned_runtimes(root))`），无需设 `WORKBUDDY_EXE`。若用上游原版覆盖导致补丁丢失、报 `AUTH_ERROR / HELPER_PROTOCOL`，只报告原因，不要擅自扩大修改范围；临时应急可设 `WORKBUDDY_EXE` 指向 `versions\<版本>\WorkBuddy-app.exe`。
