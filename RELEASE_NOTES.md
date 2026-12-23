# G7615V2 下行光纤 OMCI 纳管与 #323 实验固件（2026-12-23）

基于 `fxfall/ZWRT` `next` 的 `dcf957a0` 基线，保留旧 `zte-meshd` + `luci-app-zte-mesh`、`luci-app-prism`、G7615V2 DTS LED GPIO 修复和物理无线灯常亮，不包含 EasyTier。本 Release 收录 #323 下行光纤 FTTR/OMCI 实验链的三个固件包和对应校验和。

## 资产

- `zwrt-g7615v2-legacy-mesh-woeoff-t3r77-v2serdes-stockurx-dcf957a0-squashfs-sysupgrade.bin`
  - **已验证可用，当前主猫运行版**：`t3_ranged=0x77` + V2 15 字 SerDes + 原厂 V2 GPON URX 真值（`stock V2 GPON URX`）。
  - 实测可纳管原厂 G1612 下行光纤：`OMCI_SYNCED`、`online_count=1`，从猫地址 `192.168.1.236`，持续在线无 OMCI timeout。
  - SHA256：`33e3795d880eb376475c50e38877b815224360ac27775815616afa1207152198`
- `zwrt-g7615v2-legacy-mesh-woeoff-t3r77-v2serdes-dcf957a0-squashfs-sysupgrade.bin`
  - 中间包：包含 V2 SerDes，可进入 O5，但 OMCI phase 1 仍会超时；仅用于复现和对比调试。
  - SHA256：`5fea46ec68614a5ca19661cdd84f55af20487e79b35b715e4ce35cde6c5b5df9`
- `zwrt-g7615v2-legacy-mesh-woeoff-t3r77-dcf957a0-squashfs-sysupgrade.bin`
  - 中间包：仅增加 `t3_preranged/t3_ranged=0x77`，不含 V2 SerDes，V2 硬件上无法进入 O5；仅用于复现调试过程。
  - SHA256：`3c2ffe2523e66659f79517362bf017465158ca65740777c09975ccb02de6e3f5`
- 每个包附一个 `sha256sums-*.txt`，对应改名后的 Release 资产文件。

## 说明

- 上述三个包均为 19,794,195 字节，均基于旧 `zte-meshd`、WOE off（`zte_woe_en=0`）、含 `luci-app-prism` 与 LED/无线灯修复。
- 只有 `...stockurx-dcf957a0` 通过了完整光纤 OMCI 在线验证；另外两个是 #323 中间实验包，不建议日常使用。
- 网线回传稳定包见另一个 Release：[`v2026.12.23-g7615v2-legacy-mesh`](https://github.com/notCoder001/zwrt-g7615v2/releases/tag/v2026.12.23-g7615v2-legacy-mesh)。
- 刷机前请备份主猫配置；当前家庭网络正在使用 `stockurx` 包，从猫仅走光纤，网线已拔除。