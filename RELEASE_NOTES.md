# G7615V2 下行光纤 FTTR/OMCI 纳管固件（2026-12-23）

当前唯一发布并运行的最终固件包，基于 `fxfall/ZWRT` `next`（`dcf957a0` 基线），保留旧 `zte-meshd` + `luci-app-zte-mesh`、`luci-app-prism`、G7615V2 DTS LED GPIO 修复和物理无线灯常亮，不包含 EasyTier。本包已实现 G7615V2 下行光纤 mini-OLT 纳管原厂 G1612，并默认启用 WOE on + RX BA 256。

## 资产

- `zwrt-g7615v2-legacy-mesh-woeon-t3r77-v2serdes-stockurx-dcf957a0-squashfs-sysupgrade.bin`
  - SHA256：`03edcbe628afbfe212fddd936eae53b68f070e1bce60be1b368228ab0d6babad`
  - 大小：19,794,195 字节
  - 包含：旧 `zte-meshd`、WOE on（`zte_woe_en=1`）、RX BA 256（`zte_woe_rx_ba128=0`）、`luci-app-prism`、LED/无线灯修复、`t3_ranged=0x77`、V2 15 字 SerDes、原厂 V2 GPON URX 真值（`stock V2 GPON URX`）
- `sha256sums-legacy-mesh-woeon-t3r77-v2serdes-stockurx-dcf957a0.txt`
  - 对应上述固件的校验和文件

## FTTR 组网实现

- 拓扑：上行宽带 → G7615V2（主猫/下行 mini-OLT）→ 下行光纤直连约 9.4m → 原厂 G1612（ONU/从猫，纯光纤回传，不接 LAN 网线）。
- PON 层：DTS 标记 `zte,pon-serdes-profile-v2`，内核使用 V2 15 字 SerDes profile，日志确认 `upstream RX 1.244G native (serdes=0x62002200)`。
- mini-OLT：`zte_fttr.enabled=1`、`auth_mode=auto`、`auto_bridge=1`、`bridge_interface=lan`、`hairpin=1`、`rogue_detect=1`、`max_mbps=2400`、`onu_optical_fix=1`，`t3_preranged/t3_ranged=0x77`；ONU 白名单 SN `413031307781B2F8`（alias `FTTR-ONU-1`）。
- OMCI：ONU 进入 O5 后写入原厂 V2 GPON URX 参数（`0x03004a |= 0xc00`、`0x030224=0x3f173019`、`0x030290=0x000d0034`、`0x030291=0x0000142f`、`0x030225=0x142ca637`、`0x030251 |= 1<<18`，不写 `0x030292`），完成 `uni=2 veip=1 tcont=0x8001` provision。
- WiFi 同步：`zte-meshd` 保留 `backhaul_mode='wired'`（仅允许有线/光纤回程）；`zte.mesh` 的 `zte-1905` 与 `fttr-omci` 两个视图均为 `backhaul_type=fttr`，1905 视图负责 SSID/密钥/信道/漫游同步。

## 运行效果

- FTTR：`OMCI_SYNCED`、`online=true`、`online_count=1`，持续在线超过 20 分钟无 OMCI timeout/offline/retry。
- 从猫：IP `192.168.1.236`，主猫 ping 约 `0.95ms`，MAC 在 `fttr0` 桥中；LAN 网线已拔除，无 `br-lan ... own address` 环路。
- 无线：主猫 5G `ch36 / 160MHz`，G1612 5G `ch48 / 160MHz`；beacon 实测从猫为 HE160；手机已在主猫侧确认 WiFi6 HE160。
- 无线速率：WOE off 时最高约 500M；WOE on + RX BA 128 约 1000M；WOE on + RX BA 256 约 1200M（接近宽带极限），且仍保持 WiFi6 HE160 2SS 关联。
- 光功率：从猫收光约 `-6.4 dBm`（偏高预警但不影响链路），主猫下行发光约 `-2.43 dBm`，从猫上行发光约 `-2.0 dBm`；建议后续加 3~5 dB 衰减器或 1:2 分光器，把收光降到 `-9~-12 dBm`。

## 说明

- 这是当前主猫正在运行的版本，也是本仓库唯一保留的发布包。
- 从猫仅走光纤，LAN 网线需拔除，避免环路。
- 刷机前请备份主猫配置。