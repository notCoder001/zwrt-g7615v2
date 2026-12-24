# ZWRT G7615V2 定制固件

本仓库记录基于 [`fxfall/ZWRT`](https://github.com/fxfall/ZWRT) `next`（`dcf957a0` 基线）的 **ZTE G7615V2（ZX279133）** 定制固件成果。当前唯一发布并运行的是下面这个固件包，已经实现 **G7615V2 下行光纤 FTTR/OMCI 纳管原厂 G1612**，并在本次整合中把 `zte-fttrd` 与上游 `next` 保持一致。

## 最终固件包

**`legacy-mesh-fttrd-upstream-dcf957a0`**

- Release：[`v2026.12.24-g7615v2-fttrd-upstream`](https://github.com/notCoder001/zwrt-g7615v2/releases/tag/v2026.12.24-g7615v2-fttrd-upstream)
- 固件文件：`zwrt-g7615v2-legacy-mesh-fttrd-upstream-dcf957a0-squashfs-sysupgrade.bin`
- 大小：19,814,675 字节
- SHA256：`7ff38e4cced473e32d841b171972d89115a97d8fb1c275def3bbbaddcffd8916`
- 校验文件：`sha256sums-legacy-mesh-fttrd-upstream-dcf957a0.txt`

包含内容：

- 基于 `r0-dcf957a0`，保留并重新编入旧 `zte-meshd` + `luci-app-zte-mesh`（从 `f3f64be` 恢复），继续提供旧版 Mesh 组网页面与 1905/FTTR 节点合并
- `zte-fttrd` 直接使用上游 `next`（`9af2f68b`）最新包，与上游源码完全一致（`PKG_RELEASE=30`），包含 #455、#459、#496、#499、#500、#501、#502、#535 等 FTTR 修复
- `luci-app-prism`
- 本批 G7615V2 DTS LED GPIO 修复（电源/无线灯互换），物理无线灯常亮
- `zte_woe_en=1`、`zte_woe_rx_ba128=0`（WOE on，RX BA 256）
- 组网页面 UI 修复已重新编译进固件：合并重复 G1612 节点、修正在线节点数、5G 显示、过滤伪 `eth0` 上联、光路健康判断
- 不包含 EasyTier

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
          ├── 管理地址：当前 192.168.1.2（由主猫链路/DHCP 分配，曾用 192.168.1.236）
          ├── 5G：ch48 / 160MHz（HE160 / 11ax）
          └── SSID：xiaodu / xiaodu-5G
```

只走 G7615V2 下行光纤；主机与从猫之间通过 `fttr0` 桥接。

### 关键实现

1. **V2 SerDes 匹配**
   - DTS 的 `zx279201` 节点增加 `zte,pon-serdes-profile-v2`。
   - 上游 `zte-fttrd` #496/#500/#521 路径在 G7615V2 上使用 1.244G native 接收，启动日志：`upstream RX 1.244G native (serdes=0x62002200)`。

2. **mini-OLT / FTTR 服务配置**
   - `/etc/config/zte_fttr`：`enabled=1`、`auth_mode=auto`、`auto_bridge=1`、`bridge_interface=lan`、`hairpin=1`、`rogue_detect=1`、`guaranteed_mbps=100`、`max_mbps=2400`、`iptv_vlan=0`、`onu_optical_fix=1`。
   - ONU 白名单：SN `413031307781B2F8`，alias `FTTR-ONU-1`，`whitelisted=1`。

3. **上游 `zte-fttrd` 与 OMCI 纳管**
   - `zte-fttrd` 与上游 `next` 最新源码一致，运行状态 `urx_profile=native`、`dba_mode=static`。
   - ONU 完成 `O3 → O4 → O5 ONLINE`；O5 后执行 OMCI provision：`uni=2 veip=1 tcont=0x8001`。
   - `zte-fttrd` 进入 `OMCI_SYNCED`，`online=true`，`online_count=1`。
   - 从猫 MAC `a0:10:77:81:b2:f8` 出现在 `fttr0` 的 bridge FDB 中，管理地址通过 `fttr0` 可达。

4. **WiFi 同步与漫游**
   - 保留旧 `zte-meshd`，`zte_mesh.global.backhaul_mode='wired'` 在本固件语义为“只允许有线/光纤回程”。
   - `zte.mesh` 将 1905 视图与 FTTR OMCI 视图按 SN/MAC 合并为同一个 G1612 节点，`online_nodes=2`、`fttr_merged=true`；1905 视图负责 WiFi 同步和漫游，不是额外有线组网。
   - 组网页面显示修正（`g7615v2-mesh-ui-fix.patch`）已编译进本包。
   - `zte-meshd` 负责 `zmesh_managed` 无线接口，不能整体停用。

### 建链顺序

1. 内核加载 V2 SerDes profile，下行 PON 以 1.244G native 模式建立。
2. `zte-fttrd` 启动 mini-OLT，完成 ONU 发现与测距。
3. ONU 进入 O5 后，由上游 `zte-fttrd` 完成 OMCI provision。
4. OMCI 完成 provision，FTTR 状态切换为 `OMCI_SYNCED`，从猫加入 `fttr0` 桥。
5. `zte-meshd` 通过 1905/FTTR 视图同步 SSID、密钥、信道与漫游信息，原厂 G1612 作为纯光纤从猫工作。

## 运行效果

| 项目 | 验证结果 |
| --- | --- |
| FTTR 状态 | `state=OMCI_SYNCED`、`online=true`、`online_count=1` |
| 从猫管理 | 当前 `192.168.1.2`（曾用 `192.168.1.236`），主猫 ping 约 `1ms`，网线已拔除，仅走 `fttr0` |
| 下行光路 | `fttr0` UP；从猫收光约 `-6.4 dBm`，主猫下行发光约 `-2.43 dBm`，距离约 9.4m，无分光器 |
| 主猫无线 | 5G `ch36 / 160MHz` |
| 从猫无线 | 5G `ch48 / 160MHz`，`BandWidth=160MHz`、`Standard=ax`、`11axMode=1` |
| 无线速率 | WOE off 最高约 500M；WOE on + RX BA 128 约 1000M；WOE on + RX BA 256 约 1200M（接近宽带极限） |

补充说明：

- 从猫 5G 在 8080 隐藏页确认保持 `BandWidth=160MHz`、`Channel=48`、`Standard=ax`、`11axMode=1`；主猫侧 `wifi_gen` 取决于终端重新关联，偶有终端仍显示 `wifi_gen=5`，重新连接或重新提交 8080 配置可恢复。
- 从猫收光 `-6.5 dBm` 在短距 FTTR 链路属正常范围；页面告警阈值已按过载 `> -2 dBm` / 偏强 `> -4 dBm` 判断，不再误报“光功率偏强”。

## 上游 PR：#535 `zte-fttrd` 静态 DBA BWmap 卡死恢复

- **PR**：[`fxfall/ZWRT#535`](https://github.com/fxfall/ZWRT/pull/535)（base `fxfall/ZWRT:next`，来源 `notCoder001:fix/fttrd-bwmap-recovery`）
- **状态**：已合入上游 `next`，提交 `5b22dc72 zte-fttrd: recover from static DBA BWmap commit stalls (#535)`，作者 `notCoder`。
- **修复内容**：记录失败阶段（`cpu_claim` / `swovr_clear` / `cbas_read` / `active_cycle` / `write_bwmap`）；连续 3 次 `BWmap commit` 失败后重初始化静态 DBA maps，30 秒限频一次。
- 最终固件包已包含该提交；本次 OMCI 卡死问题不走 BWmap 路径，不能由 #535 解决。

## 已知问题

- **从猫重启后 OMCI 卡死**：从猫重启/断电后可能出现 `O5 ONLINE → OMCI timeout phase 1/phase 4 → MIB upload stopped → offline` 循环；主猫侧重启 `zte-fttrd` 有时可恢复，严重时需要从猫断电 1 分钟以上冷启动。上游 #459 的自动重注册限定 `urx_2x` 且另有从猫在服务，G7615V2 单只 G1612 不会触发，因此当前固件保持与上游一致，不做本地放宽。
- **LED 剩余灯位**：`光纤接入`、`光下联` 等仍需上游后续确认；WPS 存在 `gpio0.5` / `gpio0.6` 两批硬件差异。
- **旧版 Mesh 页面**：上游 `next` 已移除 `zte-meshd` / `luci-app-zte-mesh` 并转向 `zmesh`；本固件为保持已验证的 FTTR 纳管继续保留旧组件，和上游新 `zmesh` 路线不同。

## 仓库内容

- [`PROGRESS.md`](./PROGRESS.md)：完整排查、实验、编译和现网验证记录
- [`build-dev2.md`](./build-dev2.md)：dev2 编译环境与构建命令
- [`issue-323-g7615v2-stock-urx-success.md`](./issue-323-g7615v2-stock-urx-success.md)：#323 修复与验证存档
- [`issue-323-g7615v2-field-data.md`](./issue-323-g7615v2-field-data.md)：#323 光路/OMCI 实测数据
- [`g7615v2-mesh-ui-fix.patch`](./g7615v2-mesh-ui-fix.patch)：旧 `zte-meshd` Mesh 页面显示与 FTTR 合并修复
- [`g7615v2-fttrd-bwmap-recovery.patch`](./g7615v2-fttrd-bwmap-recovery.patch)、[`g7615v2-fttrd-bwmap-recovery-upstream-next.patch`](./g7615v2-fttrd-bwmap-recovery-upstream-next.patch)：PR #535 补丁存档
- [`ferroos4-ui-migration-notes.md`](./ferroos4-ui-migration-notes.md)：FerroOS 4 页面设计评估

## 相关 Issue / PR

- #323：G7615V2 下行 mini-OLT / FTTR / OMCI 问题（**已验证成功，已回复上游**）
- #414：本批 G7615V2 电源/无线 LED GPIO 互换（本地已修复，其他灯位跟随上游）
- PR #535：`zte-fttrd` 静态 DBA BWmap 卡死恢复（**已合入上游**）

## 注意

- 主猫是家庭生产网络，刷机前先备份配置。
- 从猫同时接光纤和 LAN 网线会产生环路（`br-lan ... own address` 日志）；纯光纤组网时请拔掉从猫网线。
- 从猫管理地址以主猫链路实际分配为准：当前为 `192.168.1.2`，此前曾为 `192.168.1.236`；不要写死旧地址。
- 仓库只发布当前最终运行包，不提交其他版本固件；二进制仅通过 GitHub Release 提供。