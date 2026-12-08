# AODashboard

iPad mini 2 上的常亮墙面看板：一张大号时钟卡片，加四个环境数据方块。UIKit 实现，部署目标 iOS 12.0。

![看板主界面](docs/screenshots/dashboard.png)

## 功能

- **时钟**：Futura Medium 420 pt 数字，每个数字占固定 advance 槽位，任何数字组合下位置都不漂移；秒数在浮动徽章里，徽章光晕每分钟呼吸 12 次。
- **四个 175 pt 方块**：每格显示一个指标，短按可切换到配对项（温度、湿度、PM2.5 在室内与室外之间切换，室内CO₂ 与室外气压互相切换），同一指标不能重复出现。
- **八个指标**：室内温度 / 湿度 / PM2.5 / CO₂，室外温度 / 湿度 / PM2.5 / 气压。每格底部有一行说明：温度与湿度显示当日高低，室外湿度显示所在城市，室外PM2.5 显示风向与风力，室内PM2.5 与 CO₂ 显示当日峰值，室外气压显示紫外线等级。
- **室外数据**：iPad 自己用 GPS 定位后直连 Open-Meteo，每 10 分钟刷新一次；城市名来自 GPS 反查；日夜外观跟随所在地的真实日出日落。
- **失败不留旧值**：某个数据源取不到时，对应方块立刻变成红色光晕加 `--`，不会保留上一次成功的数值。
- **设置**：长按时钟卡片 1.5 秒打开，可切换外观（自动 / 日间 / 夜间）、亮度（自动 / 时间表）、恢复默认方块。

室内数据源（Mac 上的米家 / Homebridge 数据桥）尚未接入，所以室内方块目前恒为失败态：

![室内源离线](docs/screenshots/offline.png)

## 目标设备

iPad mini 2（iPad4,6，蜂窝版带 GPS），iPadOS 12.5.8，768 × 1024 竖屏；横屏与倒置竖屏同样支持，横屏时方块改为右侧一列。

## 构建

需要 Xcode 16.2 与 XcodeGen。工程文件由 `project.yml` 生成，仓库不跟踪 `.xcodeproj`：

```
./scripts/build.sh
```

脚本会先跑 `xcodegen generate`，再做未签名的 Release 构建，产出 `build/AODashboard-unsigned.ipa`（minos 12.0、arm64、iPad-only）。增删源文件后重新执行即可，不需要手动维护工程文件。

## 安装到 iPad

用 Sideloadly 打开 `build/AODashboard-unsigned.ipa`，用 Apple ID 签名后安装；免费账号的签名 7 天过期，到期重新签一次。

## 目录

| 路径 | 内容 |
|---|---|
| `AODashboard/` | 源码（UIKit + CoreLocation + URLSession） |
| `project.yml` | 工程定义，XcodeGen 的输入 |
| `scripts/` | `build.sh` 构建与打包，`logs.sh` 设备日志 |
| `Tools/` | 图标生成与设计稿 |
| `docs/` | 设计稿与界面截图 |
