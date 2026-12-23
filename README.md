# ZWRT G7615V2 定制固件

本仓库记录基于 [`fxfall/ZWRT`](https://github.com/fxfall/ZWRT) `next`（`dcf957a0` 基线）的 **ZTE G7615V2（ZX279133）** 定制固件成果。当前唯一发布并运行的是下面这个固件包，已经实现 **G7615V2 下行光纤 FTTR/OMCI 纳管原厂 G1612**。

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

## FTTR 组网实现

### 拓扑

```text
上行宽带
   │
   ▼
ZTE G7615V2（主猫 / 下行 mini-OLT）
   ├── LAN / WiFi：192.168.1.1/24
   │      SSID：xiaodu / xiaodu-5G
   │
   └── 下行光纤（GPON，直连约 9.4m）
          │
          ▼
      原厂 ZTE G1612（ONU / 从猫，纯光纤回传）
          ├── 管理地址：192.168.1.236
          ├── 5G：ch48 / 160MHz（HE160）
          └── SSID：xiaodu / xiaodu-5G
```

从猫不再接 LAN 网线，只走 G7615V2 下行光纤；主机与从猫之间通过 `fttr0` 桥接，不再有 `lan3` / `fttr0` 双路径环路。

### 关键实现

1. **V2 SerDes 匹配**
   - DTS 的 `zx279201` 节点增加 `zte,pon-serdes-profile-v2`。
   - `zx279201.ko` 在通用 GPON profile 上覆盖 V2 15 字 SerDes 表（`zx201_pon_gpon_profile_v2`，`0x06004c=0x62002200`）。
   - 启动日志：`upstream RX 1.244G native (serdes=0x62002200)`。

2. **mini-OLT / FTTR 服务配置**
   - `/etc/config/zte_fttr`：`enabled=1`、`auth_mode=auto`、`auto_bridge=1`、`bridge_interface=lan`、`hairpin=1`、`rogue_detect=1`、`guaranteed_mbps=100`、`max_mbps=2400`、`iptv_vlan=0`、`onu_optical_fix=1`。
   - `t3_preranged='0x77'`、`t3_ranged='0x77'`，由 `zte-fttrd` 用于 Type3 前导配置（补丁 `g7615v2-t3-ranged-test.patch`）。
   - ONU 白名单：SN `413031307781B2F8`，alias `FTTR-ONU-1`，`whitelisted=1`。

3. **原厂 V2 GPON URX 稳态接收参数**
   - 仅改 `t3_ranged` 或只补 V2 SerDes 时，链路能进 O5，但 OMCI phase 1 仍会超时。
   - 最终按原厂 `xpondrvARM32.bin` 的 `pontype49 + FPP` 路径写入原厂 URX 真值（补丁 `g7615v2-v2-stock-urx.patch`，见下方摘要），日志出现 `stock V2 GPON URX`。

4. **OMCI 纳管与桥接**
   - ONU 完成 `O3 → O4 → O5 ONLINE`；O5 后立即执行 OMCI provision：`uni=2 veip=1 tcont=0x8001`。
   - `zte-fttrd` 进入 `OMCI_SYNCED`，`online=true`，`online_count=1`。
   - 从猫 MAC `a0:10:77:81:b2:f8` 出现在 `fttr0` 的 bridge FDB 中，管理地址通过 `fttr0` 可达。

5. **WiFi 同步与漫游**
   - 保留旧 `zte-meshd`，`zte_mesh.global.backhaul_mode='wired'` 在本固件语义为“只允许有线/光纤回程”。
   - `zte.mesh` 同时显示 `a0107781b2f8`（`zte-1905`）和 `fttr-413031307781b2f8`（`fttr-omci`）两个视图，`backhaul_type` 均为 `fttr`；1905 视图负责 WiFi 同步和漫游，不是额外有线组网。
   - 从猫 `node_a0107781b2f8` 覆盖 `band_5g_channel=48`、`band_5g_htmode=HE160`，与主猫 `ch36 / 160MHz` 配合。
   - `zte-meshd` 负责 `zmesh_managed` 无线接口，不能整体停用。

### 建链顺序

1. 内核加载 V2 SerDes profile，下行 PON 以 1.244G native 模式建立。
2. `zte-fttrd` 启动 mini-OLT，使用 `t3_preranged/t3_ranged=0x77` 完成 ONU 发现与测距。
3. ONU 进入 O5 后，`zte-fttrd` 写入原厂 V2 URX 参数（`stock V2 GPON URX`）。
4. OMCI 完成 provision，FTTR 状态切换为 `OMCI_SYNCED`，从猫获得 `192.168.1.236` 并加入 `fttr0` 桥。
5. `zte-meshd` 通过 1905/FTTR 视图同步 SSID、密钥、信道与漫游信息，原厂 G1612 作为纯光纤从猫工作。

## 运行效果

| 项目 | 验证结果 |
| --- | --- |
| FTTR 状态 | `state=OMCI_SYNCED`、`online=true`、`online_count=1` |
| 稳定性 | 连续在线超过 20 分钟，无 `OMCI timeout` / `offline` / `retry` 循环 |
| 从猫管理 | `192.168.1.236`，主猫 ping 约 `0.95ms`，网线已拔除，仅走 `fttr0` |
| 下行光路 | `fttr0` UP；从猫收光约 `-6.4 dBm`，主猫下行发光约 `-2.43 dBm`，从猫上行发光约 `-2.0 dBm`，距离约 9.4m，无分光器 |
| 主猫无线 | 5G `ch36 / 160MHz` |
| 从猫无线 | 5G `ch48 / 160MHz`，beacon 实测 VHT 160MHz 兼容编码 + HE Operation，实际 HE160 |
| 手机协商 | 已确认可在主猫侧以 WiFi6 HE160 关联（`HE-MCS 11 / 160MHz`，Tx 约 1201Mbps / Rx 约 865Mbps） |
| 环路检查 | 拔掉从猫 LAN 网线后无 `br-lan ... own address` 环路日志 |

补充说明：

- `zte.mesh` 页面显示从猫 `HE20` / `bw_mhz=20` 是 `zte-meshd` 对 1905 上报字段的显示解析问题，不是实际频宽；抓 beacon 已确认从猫为 HE160。
- 从猫收光 `-6.4 dBm` 属于系统 `-8~-6 dBm` 的偏高预警区，目前不影响 OMCI 和 ping；后续可在下行光纤串 3~5 dB 衰减器或 1:2 分光器，把收光降到 `-9~-12 dBm` 更稳妥。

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