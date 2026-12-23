# ZWRT G7615V2 定制固件记录

本仓库记录基于 [`fxfall/ZWRT`](https://github.com/fxfall/ZWRT) 的 **ZTE G7615V2（ZX279133）** 定制固件修改、问题排查、编译与验证结果。当前已打通两条原厂 G1612 从猫路线：

- **网线回传**：保留旧 `zte-meshd` + `luci-app-zte-mesh`，可纳管原厂 G1612。
- **下行光纤 FTTR/OMCI**：补齐 G7615V2 的 V2 SerDes、Type3 前导和原厂 V2 GPON URX 参数后，主猫下行 mini-OLT 可稳定纳管原厂 G1612；对应上游 issue #323。

> 仓库不含设备密码、SSH 私钥、固件镜像或原厂分区备份；固件包仅通过 GitHub Release 发布，主分支不提交二进制。

## 上游基线

- 上游仓库：[`fxfall/ZWRT`](https://github.com/fxfall/ZWRT)
- 跟踪分支：`next`
- 组件基点提交：`dcf957a0c4ac58f89c193d1875f49a79512166b2`
- 提交时间：`2026-12-22 00:01:30 +0800`
- 提交标题：`zmesh: prevent 5G open WSC password leak and support split-band in TPDS (#386)`
- 旧 meshd 源码来源：`f3f64be1659b6ea7fbb8771d9f4ba053ed55b116`（2026-12-19，上游迁移到 zmesh 前）
- 合并策略：暂不并入上游新 `zmesh` 栈，保留已验证可用的旧 `zte-meshd` + 光纤 OMCI 组合；待上游合入 #323 或确实需要新 `zmesh` 功能时再重做合并。

## 当前成果

| 项目 | 状态 |
| --- | --- |
| 原厂 G1612 有线回传纳管 | 已验证，稳定包 `legacy-mesh-woeoff-dcf957a0` / `legacy-mesh-dcf957a0` |
| 原厂 G1612 下行光纤 FTTR/OMCI 纳管 | **已验证成功**，当前运行 `legacy-mesh-woeoff-t3r77-v2serdes-stockurx-dcf957a0` |
| #323 上游沟通 | 已在 `fxfall/ZWRT#323` 发布复现、寄存器真值、补丁与验证结果，见 [`issue-323-g7615v2-stock-urx-success.md`](./issue-323-g7615v2-stock-urx-success.md) |
| WOE 关闭规避分支 | 已验证 WOE off 下主猫 WiFi6/160MHz 正常；当前运行包保持 `zte_woe_en=0` |
| 本批 LED GPIO 修复 | 电源/无线 LED GPIO 互换修复，物理无线灯设为常亮，已进全部保留包 |
| Prism / EasyTier | 保留 `luci-app-prism`；不加入 EasyTier |

## 当前主猫状态（2026-12-23）

- 主网关：ZTE G7615V2，运行 `legacy-mesh-woeoff-t3r77-v2serdes-stockurx-dcf957a0`（`r0-dcf957a0` + 本地补丁）。
- 从猫：原厂 G1612，**已拔掉 LAN 网线，仅走下行光纤**；FTTR 状态 `OMCI_SYNCED`、`online_count=1`，持续在线无 OMCI timeout/offline/retry。
- 从猫当前 DHCP 地址 `192.168.1.236`（旧 `192.168.1.2` 已失效），主猫 ping 约 1ms，MAC 在 `fttr0`。
- 无线：主猫 5G `ch36 / 160MHz`，G1612 5G `ch48 / 160MHz`；手机在主猫侧已确认 WiFi6 HE160。`zte.mesh` 页面显示从猫 `HE20` 是 1905 上报 `bw_mhz=20` 的显示解析问题，不是实际频宽。
- 光功率：从猫收光约 `-6.4 dBm`，系统提示偏强；不影响当前链路，建议后续在下行光纤串 3~5 dB 衰减器或 1:2 分光器（目标收光 `-9~-12 dBm`）。
- 编译环境：`dev2`（`192.168.1.18`，4 vCPU / 7.2 GiB RAM），源码 `/root/zwrt-build/ZWRT`。

## 固件包与 Release

本机 `firmware-builds/` 保留 5 个有意义的固件包（均仅含 `squashfs-sysupgrade.bin` 与校验文件），并已按用途分别上传 Release：

### 稳定包：旧 `zte-meshd` 网线回传（[v2026.12.23-g7615v2-legacy-mesh](https://github.com/notCoder001/zwrt-g7615v2/releases/tag/v2026.12.23-g7615v2-legacy-mesh)）

| 目录 | 用途 | SHA256 |
| --- | --- | --- |
| `legacy-mesh-woeoff-dcf957a0` | 网线回传稳定版，`zte_woe_en=0`，旧 `zte-meshd`、prism、LED 修复、无线灯常亮 | `cfc09e4a2008e357bd98e8b8205894097d494f49f3d0963687b22823b94bfd0c` |
| `legacy-mesh-dcf957a0` | 网线回传基础版，WOE 开启，其余同上 | `45b11c80c5649c76a9ac0582c732f5b7952753fa8bc173e51d08cf1b10120318` |

### #323 下行光纤实验链（[v2026.12.23-g7615v2-fttr-omci](https://github.com/notCoder001/zwrt-g7615v2/releases/tag/v2026.12.23-g7615v2-fttr-omci)）

| 目录 | 说明 | SHA256 |
| --- | --- | --- |
| `legacy-mesh-woeoff-t3r77-dcf957a0` | 中间包：仅加 `t3_preranged/t3_ranged=0x77`，未含 V2 SerDes，V2 硬件无法进 O5 | `3c2ffe2523e66659f79517362bf017465158ca65740777c09975ccb02de6e3f5` |
| `legacy-mesh-woeoff-t3r77-v2serdes-dcf957a0` | 中间包：补 V2 SerDes，可进 O5，但 OMCI phase 1 仍超时 | `5fea46ec68614a5ca19661cdd84f55af20487e79b35b715e4ce35cde6c5b5df9` |
| `legacy-mesh-woeoff-t3r77-v2serdes-stockurx-dcf957a0` | **当前主猫运行包**：再补原厂 V2 GPON URX 真值，OMCI 正常同步 | `33e3795d880eb376475c50e38877b815224360ac27775815616afa1207152198` |

- Release 资产名为 `zwrt-g7615v2-<目录名>-squashfs-sysupgrade.bin` 及对应 `sha256sums-<目录名>.txt`。
- 所有包均为 19,794,195 字节；均含旧 `zte-meshd`、WOE off、`luci-app-prism`、LED 修复、无线灯常亮，不含 EasyTier。
- `t3r77` 与 `v2serdes` 仅用于复现 #323 调试过程；日常刷机使用 `stockurx` 或稳定网线包。

## #323 修复摘要

G7615V2 作为下行 mini-OLT 时，仅改 `t3_ranged` 或只补 V2 SerDes 都不够：链路能进 O5，但稳态上行接收（URX）窗口/复位参数仍沿用旧 native 值，导致 OMCI phase 1 超时。按原厂 `xpondrvARM32.bin` 中 `pontype49 + FPP` 路径反译并写入：

- `0x03004a |= 0xc00`（V2 采样/符号选择）
- `0x030224 = 0x3f173019`
- `0x030290 = 0x000d0034`
- `0x030291 = 0x0000142f`
- `0x030225 = 0x142ca637`
- `0x030251 |= 1 << 18`
- `0x030292` 不写

刷入后日志出现 `stock V2 GPON URX`，O5 后立即完成 OMCI provision，`uni=2 veip=1 tcont=0x8001`，ONU 长期保持 `OMCI_SYNCED`。完整数据与补丁说明见 [`issue-323-g7615v2-stock-urx-success.md`](./issue-323-g7615v2-stock-urx-success.md) 和 [`g7615v2-v2-stock-urx.patch`](./g7615v2-v2-stock-urx.patch)。

## 当前修改

| 文件 / 补丁 | 修改 | 状态 |
| --- | --- | --- |
| `target/linux/zte/files/arch/arm64/boot/dts/zte/zx279133-zte-g7615v2.dts` | `led_power` 改为 `gpio1.6`，`led-wlan` 改为 `gpio1.13`；`led-wlan` 去掉 `phy0tpt`，改为 `default-on` 常亮 | 已进全部保留包 |
| `target/linux/zte/image/boards/community/zte_g7615v2.mk` | 保留旧 `zte-meshd` + `luci-app-zte-mesh` 配置 | 已进全部保留包 |
| `.config` / `/etc/modules.d/mt7915e` | 启用 `luci-app-prism`、不加入 EasyTier；WOE off 包写入 `zte_woe_en=0` | 已构建并验证 |
| [`g7615v2-t3-ranged-test.patch`](./g7615v2-t3-ranged-test.patch) | `zte-fttrd` 增加 `t3_preranged/t3_ranged` UCI 选项，默认 `0x77` | 已进 #323 三个实验包 |
| [`g7615v2-v2-serdes-build.patch`](./g7615v2-v2-serdes-build.patch) | 增加 V2 15 字 SerDes profile，DTS 标记 `zte,pon-serdes-profile-v2` | 已进 `v2serdes` / `stockurx` |
| [`g7615v2-v2-stock-urx.patch`](./g7615v2-v2-stock-urx.patch) | 写入原厂 V2 GPON URX 窗口/复位寄存器真值 | **已验证，当前运行** |

## 仓库内容

- [`PROGRESS.md`](./PROGRESS.md)：按日期记录的问题、实验、编译和现网状态
- [`build-dev2.md`](./build-dev2.md)：dev2 构建环境、关键配置和命令
- [`legacy-mesh-build.md`](./legacy-mesh-build.md)：旧 `zte-meshd` 有线纳管版详细记录
- [`issue-323-g7615v2-stock-urx-success.md`](./issue-323-g7615v2-stock-urx-success.md)：#323 修复、寄存器真值与上游回复存档
- [`issue-323-g7615v2-field-data.md`](./issue-323-g7615v2-field-data.md)：issue #323 光路/OMCI 实测数据
- [`issue-411-5g-160mhz-tx-failure.md`](./issue-411-5g-160mhz-tx-failure.md)：issue #411 160MHz 下行失效记录
- [`g7615v2-current-changes.patch`](./g7615v2-current-changes.patch)、[`g7615v2-legacy-mesh-changes.patch`](./g7615v2-legacy-mesh-changes.patch)：DTS/mk 修改补丁
- [`ferroos4-ui-migration-notes.md`](./ferroos4-ui-migration-notes.md)：FerroOS 4 页面设计评估

## 相关 Issue

- #323：G7615V2 下行 mini-OLT / FTTR / OMCI 问题（**已定位并验证成功，已回复上游**）
- #359：G7615V2 有线回传纳管 G1612（旧版 `r0-f3f64be` 验证）
- #411：5G 160MHz 下行失效（当前包未复现，手机侧 WiFi6 正常）
- #414：本批 G7615V2 电源/无线 LED GPIO 互换（本地已修复）

## 注意

- 主猫是家庭生产网络，刷机前先备份配置；当前运行 `legacy-mesh-woeoff-t3r77-v2serdes-stockurx-dcf957a0`。
- 不加入 `EasyTier`。
- 旧固件的 `/etc/init.d/ledswap` 只是临时运行时对调；标准 `sysupgrade` 不会保留它。
- 从猫同时接光纤和 LAN 网线会产生环路（`br-lan ... own address` 日志），纯光纤组网时请拔掉从猫网线。
- G1612 当前纯光纤地址为 `192.168.1.236`，不要再用旧的 `192.168.1.2`。