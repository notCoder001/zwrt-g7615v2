# G7615V2 旧 zte-meshd 有线纳管固件（2026-12-23）

基于 `fxfall/ZWRT` `next` 的 `dcf957a0` 基线，恢复旧 `zte-meshd` + `luci-app-zte-mesh`，支持网线回传纳管原厂 G1612。两个固件均包含 `luci-app-prism`、本批 G7615V2 DTS LED GPIO 修复（电源/无线灯互换）和物理无线灯常亮，不包含 EasyTier。

## 资产

- `zwrt-g7615v2-legacy-mesh-woeoff-dcf957a0-squashfs-sysupgrade.bin`：**当前主猫运行版**，`zte_woe_en=0`（WOE off）。
  - SHA256：`cfc09e4a2008e357bd98e8b8205894097d494f49f3d0963687b22823b94bfd0c`
- `zwrt-g7615v2-legacy-mesh-dcf957a0-squashfs-sysupgrade.bin`：旧 meshd 有线纳管基础版，WOE 保持开启。
  - SHA256：`45b11c80c5649c76a9ac0582c732f5b7952753fa8bc173e51d08cf1b10120318`
- 两个 `sha256sums-*.txt` 为对应原始校验和文件。
- 刷机前请备份主猫配置；当前家庭网络正在使用 WOE off 版本。