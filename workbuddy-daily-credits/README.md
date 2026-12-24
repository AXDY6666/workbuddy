# 每日签到领积分（Daily Credits Helper）

把 WorkBuddy 每日签到与成长中心领奖做成一个可安装、可分享的插件。

## 组件

- **技能 `wb-credit-helper`**：`skills/wb-credit-helper/SKILL.md`，附带 `scripts/signin.py`（单文件、仅 Python 标准库）、`scripts/install-daily9.ps1`、`scripts/install-windows.ps1` 和 `references/automation-prompt.txt`。
- **连接器 / 命令行工具**：无。本插件不联网配置第三方服务，也不声明任何密钥或令牌。
- **图标**：`ai.workbuddy/assets/icon.svg`（自动生成，可自行替换）。

## 首次使用

1. 在**自己的** WorkBuddy 桌面端登录自己的账号。
2. 启用本插件，然后直接说「签到」「领积分」或「帮我配置每天 9 点自动签到」。
3. 助手会先用完整路径 Python 跑 `doctor` 与 `status` 自检，再执行或配置定时任务。

推荐每天 9 点单次执行，二选一：
- **WorkBuddy 定时自动化**：RRULE `FREQ=DAILY;BYHOUR=9;BYMINUTE=0`，提示词见 `skills/wb-credit-helper/references/automation-prompt.txt`（无需管理员权限，运行会耗少量模型 Token）。
- **Windows 计划任务**：管理员 PowerShell 运行 `skills/wb-credit-helper/scripts/install-daily9.ps1`，注册 `WorkBuddyDaily9`（零 Token、无窗口）。

## 为什么一天只跑一次

脚本内置派猫时序：先领前一天到站的旅行礼物（`arrived → claim`），领成功才派今天的 Buddy（`idle → depart`），仍在路上则跳过。每天 9:00 跑一次即可实现「今天派猫、明天先领再派」。

## 边界与许可

- **一人一机一账号**：仅读取本机登录态，不代跑他人账号、不批量多账号；不外发 `signin.log`，不索要明文密码或验证码。
- 非官方工具，签到接口来自客户端逆向，客户端/服务端升级可能失效，账号使用风险自担。
- 仅 Windows 10/11 支持计划任务安装器；macOS / Linux 只能前台手动执行。
- 签到逻辑基线为 MIT 项目 `88lin/workbuddy-auto-signin`（`main@1e5d365`），本插件增加注释、每天 9 点配置与 WorkBuddy 5.13.x 版本化运行时探测适配，未改签到与凭据解密逻辑。许可见 `LICENSE`。
