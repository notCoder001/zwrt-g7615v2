# ZWRT G7615V2 定制固件

本仓库记录基于 [`fxfall/ZWRT`](https://github.com/fxfall/ZWRT) `next`（`dcf957a0` 基线）的 **ZTE G7615V2（ZX279133）** 定制固件成果。当前唯一发布并运行的是下面这个固件包：

## 最终固件包

**`legacy-mesh-woeoff-t3r77-v2serdes-stockurx-dcf957a0`**

- Release：[`v2026.12.23-g7615v2-fttr-omci`](https://github.com/notCoder001/zwrt-g7615v2/releases/tag/v2026.12.23-g7615v2-fttr-omci)
- 固件文件：`zwrt-g7615v2-legacy-mesh-woeoff-t3r77-v2serdes-stockurx-dcf957a0-squashfs-sysupgrade.bin`
- 大小：19,794,195 字节
- SHA256：`33e3795d880eb376475c50e38877b815224360ac27775815616afa1207152198`
- 校验文件：`sha256sums-legacy-mesh-woeoff-t3r77-v2serdes-stockurx-dcf957a0.txt`

包含内容：

- 基于 `r0-dcf957a0`，保留旧 `zte-meshd` + `luci-app-zte-mesh`
- `zte_woe_en=0`（WOE off）
- `luci-app-prism`
- 本批 G7615V2 DTS LED GPIO 修复（电源/无线灯互换），物理无线灯常亮
- 不包含 EasyTier
- `t3_preranged=0x77`、`t3_ranged=0x77`
- V2 15 字 SerDes profile
- 原厂 V2 GPON URX 寄存器真值，用于下行光纤 mini-OLT / OMCI 纳管原厂 G1612

## 当前验证状态

- 主猫当前运行本包：`G7615V2`，LAN `192.168.1.1/24`。
- 从猫原厂 `G1612` 仅走下行光纤，LAN 网线已拔除；FTTR 状态 `OMCI_SYNCED`、`online_count=1`，持续在线无 OMCI timeout/offline/retry。
- 从猫当前地址 `192.168.1.236`，主猫 ping 约 1ms。
- 主猫 5G `ch36 / 160MHz`，G1612 5G `ch48 / 160MHz`；手机在主猫侧已确认 WiFi6 HE160。`zte.mesh` 页面显示从猫 `HE20` 是 1905 上报 `bw_mhz=20` 的显示解析问题，不是实际频宽。
- 从猫收光约 `-6.4 dBm`，系统提示偏强；当前不影响链路，后续可在下行光纤串 3~5 dB 衰减器或 1:2 分光器，目标收光 `-9~-12 dBm`。

## #323 修复摘要

G7615V2 作为下行 mini-OLT 时，仅修改 `t3_ranged` 或只补 V2 SerDes 都不够：链路能进 O5，但稳态上行接收仍使用旧 native 参数，导致 OMCI phase 1 超时。最终按原厂 `xpondrvARM32.bin` 的 `pontype49 + FPP` 路径写入：

- `0x03004a |= 0xc00`
- `0x030224 = 0x3f173019`
- `0x030290 = 0x000d0034`
- `0x030291 = 0x0000142f`
- `0x030225 = 0x142ca637`
- `0x030251 |= 1 << 18`
- `0x030292` 不写

日志确认出现 `stock V2 GPON URX`，O5 后立即完成 OMCI provision（`uni=2 veip=1 tcont=0x8001`）。完整记录见 [`issue-323-g7615v2-stock-urx-success.md`](./issue-323-g7615v2-stock-urx-success.md) 和 [`g7615v2-v2-stock-urx.patch`](./g7615v2-v2-stock-urx.patch)。

## 仓库内容

- [`PROGRESS.md`](./PROGRESS.md)：完整排查、实验、编译和现网验证记录
- [`build-dev2.md`](./build-dev2.md)：dev2 编译环境与构建命令
- [`issue-323-g7615v2-stock-urx-success.md`](./issue-323-g7615v2-stock-urx-success.md)：#323 修复、寄存器真值与上游回复存档
- [`issue-323-g7615v2-field-data.md`](./issue-323-g7615v2-field-data.md)：#323 光路/OMCI 实测数据
- [`g7615v2-t3-ranged-test.patch`](./g7615v2-t3-ranged-test.patch)、[`g7615v2-v2-serdes-build.patch`](./g7615v2-v2-serdes-build.patch)、[`g7615v2-v2-stock-urx.patch`](./g7615v2-v2-stock-urx.patch)：最终包叠加的补丁
- [`issue-411-5g-160mhz-tx-failure.md`](./issue-411-5g-160mhz-tx-failure.md)：issue #411 记录
- [`ferroos4-ui-migration-notes.md`](./ferroos4-ui-migration-notes.md)：FerroOS 4 页面设计评估

## 相关 Issue

- #323：G7615V2 下行 mini-OLT / FTTR / OMCI 问题（**已定位并验证成功，已回复上游**）
- #411：5G 160MHz 下行失效
- #414：本批 G7615V2 电源/无线 LED GPIO 互换（本地已修复）

## 注意

- 主猫是家庭生产网络，刷机前先备份配置。
- 从猫同时接光纤和 LAN 网线会产生环路（`br-lan ... own address` 日志）；纯光纤组网时请拔掉从猫网线。
- G1612 当前纯光纤地址为 `192.168.1.236`，不要再用旧的 `192.168.1.2`。
- 仓库只发布当前最终运行包，不提交其他版本固件；二进制仅通过 GitHub Release 提供。