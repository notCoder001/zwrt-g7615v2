# G7615V2 下行光纤 OMCI 纳管固件（2026-12-23）

当前唯一发布并运行的最终固件包，基于 `fxfall/ZWRT` `next`（`dcf957a0` 基线），保留旧 `zte-meshd` + `luci-app-zte-mesh`、`luci-app-prism`、G7615V2 DTS LED GPIO 修复和物理无线灯常亮，不包含 EasyTier。

## 资产

- `zwrt-g7615v2-legacy-mesh-woeoff-t3r77-v2serdes-stockurx-dcf957a0-squashfs-sysupgrade.bin`
  - SHA256：`33e3795d880eb376475c50e38877b815224360ac27775815616afa1207152198`
  - 大小：19,794,195 字节
  - 包含：旧 `zte-meshd`、WOE off、`luci-app-prism`、LED/无线灯修复、`t3_ranged=0x77`、V2 15 字 SerDes、原厂 V2 GPON URX 真值（`stock V2 GPON URX`）
  - 已验证可纳管原厂 G1612 下行光纤：`OMCI_SYNCED`、`online_count=1`，从猫地址 `192.168.1.236`，持续在线无 OMCI timeout
- `sha256sums-legacy-mesh-woeoff-t3r77-v2serdes-stockurx-dcf957a0.txt`
  - 对应上述固件的校验和文件

## 说明

- 这是当前主猫正在运行的版本，也是本仓库唯一保留的发布包。
- 从猫仅走光纤，LAN 网线需拔除，避免 `br-lan ... own address` 环路。
- 刷机前请备份主猫配置。