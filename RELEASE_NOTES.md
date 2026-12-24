# G7615V2 下行光纤 FTTR/OMCI 纳管固件（2026-12-24）

当前唯一发布并运行的最终固件包 `legacy-mesh-fttrd-upstream-dcf957a0`：基于 `fxfall/ZWRT` `next`（`dcf957a0` 基线），保留旧 `zte-meshd` + `luci-app-zte-mesh`，并将 `zte-fttrd` 与上游 `next`（`9af2f68b`）保持完全一致；包含 `luci-app-prism`、G7615V2 DTS LED GPIO 修复、物理无线灯常亮、组网页面 UI 修复、WOE on + RX BA 256，不包含 EasyTier。

## 资产

- `zwrt-g7615v2-legacy-mesh-fttrd-upstream-dcf957a0-squashfs-sysupgrade.bin`
  - SHA256：`7ff38e4cced473e32d841b171972d89115a97d8fb1c275def3bbbaddcffd8916`
  - 大小：19,814,675 字节
  - 包含：旧 `zte-meshd` + `luci-app-zte-mesh`（含 `g7615v2-mesh-ui-fix.patch` 页面修复）、上游最新 `zte-fttrd`（`PKG_RELEASE=30`，含 #455/#459/#496/#499/#500/#501/#502/#535）、`luci-app-prism`、WOE on（`zte_woe_en=1`）、RX BA 256（`zte_woe_rx_ba128=0`）、DTS LED/无线灯修复
- `sha256sums-legacy-mesh-fttrd-upstream-dcf957a0.txt`
  - 对应上述固件的校验和文件

## FTTR 组网实现

- 拓扑：上行宽带 → G7615V2（主猫/下行 mini-OLT）→ 下行光纤直连约 9.4m → 原厂 G1612（ONU/从猫，纯光纤回传，不接 LAN 网线）。
- PON 层：DTS 标记 `zte,pon-serdes-profile-v2`，使用 1.244G native 接收，日志确认 `upstream RX 1.244G native (serdes=0x62002200)`；`zte-fttrd` 状态 `urx_profile=native`、`dba_mode=static`。
- mini-OLT：`zte_fttr.enabled=1`、`auth_mode=auto`、`auto_bridge=1`、`bridge_interface=lan`、`hairpin=1`、`rogue_detect=1`、`max_mbps=2400`、`onu_optical_fix=1`；ONU 白名单 SN `413031307781B2F8`（alias `FTTR-ONU-1`）。
- OMCI：ONU 完成 `O3 → O4 → O5 ONLINE` 后由上游 `zte-fttrd` 完成 provision（`uni=2 veip=1 tcont=0x8001`），状态进入 `OMCI_SYNCED`。
- WiFi 同步：保留旧 `zte-meshd`，`backhaul_mode='wired'` 表示仅允许有线/光纤回程；`zte.mesh` 合并 1905 视图与 FTTR OMCI 视图，由 1905 负责 SSID/密钥/信道/漫游同步。

## 运行效果

- FTTR：`state=OMCI_SYNCED`、`online=true`、`online_count=1`；从猫当前地址 `192.168.1.2`（曾用 `192.168.1.236`），主猫 ping 约 `1ms`，仅走 `fttr0`。
- 无线：主猫 5G `ch36 / 160MHz`，G1612 5G `ch48 / 160MHz`；8080 隐藏页确认 `BandWidth=160MHz`、`Channel=48`、`Standard=ax`、`11axMode=1`。
- 无线速率：WOE off 约 500M；WOE on + RX BA 128 约 1000M；WOE on + RX BA 256 约 1200M（接近宽带极限）。
- 光功率：从猫收光约 `-6.4 dBm`，主猫下行发光约 `-2.43 dBm`，短距无分光器；页面告警已按过载/偏强阈值修正。

## 上游提交

- PR [`fxfall/ZWRT#535`](https://github.com/fxfall/ZWRT/pull/535) 已合入上游 `next`：`5b22dc72 zte-fttrd: recover from static DBA BWmap commit stalls (#535)`，作者 `notCoder`。
- `zte-fttrd` 与本固件内上游 `next` 源码完全一致；G7615V2 单 G1612 场景下 #459 的“另一只从猫在服务 + `urx_2x`”门槛保留，不做本地放宽。

## 已知问题

- 从猫重启后可能复现 `O5 → OMCI timeout / MIB upload stopped → offline` 循环；主猫 `zte-fttrd` 重启有时恢复，严重时需从猫断电 1 分钟以上冷启动。上游 #459 自动重注册不覆盖 G7615V2 单从猫场景。
- `光纤接入`、`光下联` 等 LED 灯位仍待上游后续进展；WPS 存在 `gpio0.5` / `gpio0.6` 两批硬件差异。
- 从猫 5G 偶发被主猫上报为 `wifi_gen=5`，手机重连或 8080 隐藏页重新提交 160MHz/48 可恢复。

## 说明

- 这是当前主猫正在运行的版本，也是本仓库唯一保留的发布包。
- 从猫仅走光纤，LAN 网线需拔除，避免环路。
- 刷机前请备份主猫配置。