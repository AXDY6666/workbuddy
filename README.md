# WorkBuddy 每日签到领积分插件市场

一个 WorkBuddy 插件市场仓库，提供插件 `workbuddy-daily-credits`（v1.0.0，中文名「每日签到领积分」）。每天自动签到、领成长中心奖励与旅行礼物、派 Buddy 出门，并按口径汇报积分。

**不含任何登录凭据、令牌或 `signin.log`**；脚本只读取使用者自己电脑上的 WorkBuddy 登录态。一人一机一账号，不代跑他人账号。

## 安装（每人执行一次）

```
/plugin marketplace add https://github.com/AXDY6666/workbuddy-
/plugin install workbuddy-daily-credits@workbuddy-daily-credits-market
```

装好后先在 WorkBuddy 桌面端登录自己的账号，然后说「签到」或「帮我配置每天 9 点自动签到」。

## 更多说明

- 团队分发与升级方式见 [分发说明.md](./分发说明.md)。
- 插件使用与错误处置见 [skills/wb-credit-helper/SKILL.md](./workbuddy-daily-credits/skills/wb-credit-helper/SKILL.md)。
- 插件介绍见 [workbuddy-daily-credits/README.md](./workbuddy-daily-credits/README.md)。

## 许可

MIT，签到逻辑基线 `88lin/workbuddy-auto-signin`。
