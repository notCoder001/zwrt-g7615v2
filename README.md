# ZWRT G7615V2 定制固件

本仓库记录基于 [`fxfall/ZWRT`](https://github.com/fxfall/ZWRT) `master`（`88db977` 基线）的 **ZTE G7615V2（ZX279133）** 定制固件成果。当前开发线为 `v2.0`：上游已同步至 `88db977`，整合面板 LED 修复、Maofan 主题，并使用上游 `zmesh` 组网栈；最新已发布固件为 `v1.1`。

## 当前固件构建（v2.0）

- 构建配置：`configs/g7615v2-v2.0.config`
- 构建元数据：`configs/g7615v2-v2.0.buildinfo`
- 发布命名：构建完成后执行 `scripts/rename-firmware.sh v2.0`，生成 `zwrt-zte_g7615v2-squashfs-sysupgrade-v2.0.bin`、`zwrt-zte_g7615v2-initramfs-v2.0.itb` 及 `release-assets/`

> `v2.0` 尚未创建 GitHub Release；已完成 `88db977` 同步后的本地构建并刷新 `configs/g7615v2-v2.0.buildinfo`（`r0-11b520e1`，源码 `11b520e1`，2027-01-02）：`zwrt-zte_g7615v2-squashfs-sysupgrade-v2.0.bin` 19,108,115 字节，SHA256 `49d6ed23f9543f0d9b4ece98406c1dee9eca72c45c15b00f41e850711603d257`；`zwrt-zte_g7615v2-initramfs-v2.0.itb` 18,206,888 字节，SHA256 `c8277c8611b925ce1e26b814265b677dd18444d6bf7925944a441d67f15d0c7c`。当前已发布 Release：`latest`（`v1.1`，`v1.0` 代码线）、`v1.0.0`（`v1.0`）与 `v2026.12.25-g7615v2-maofan-ledfix`。

当前固件包含内容：

- **上游基线更新**：已同步 `master` `88db977`；`zte-fttrd 1.0.0-r48`、`luci-app-zte-fttr 1.0.0-r18`、`zte-pon-tools`/`luci-app-zte-pon 3.0.0-r48`、`luci-app-zte-sqm 2.3.0-r13` 等随上游更新
- **G7615V2 面板 LED**：
  - 电源/无线灯按本机 BOM 互换映射：`power=gpio1.6`、`wlan=gpio1.13`
  - WPS 灯本地修复：`wps=gpio0.6`（上游参考值为 `gpio0.5`）
  - `zte-wlan-led` 服务：`green:wlan` 随无线开关/状态/流量亮灭闪；`green:wps` 在 `zmesh` 配对窗口开启期间快闪（按钮或网页开启均生效），若上游 `/etc/wps-led.sh` 的 hostapd WPS 会话灯正在运行则让出控制；`98-zte-status-led` 负责启用
  - 本机 DTS 采用上游新版 G7615V2 定义（power/wlan 互换、WPS `gpio0.6`、`led-fttr`、`function="internet"`、PWM `function="fiber"`），本地仅去掉 `green:wlan` 的 `phy0tpt` 默认触发器以免与 `zte-wlan-led` 抢占；PON/LOS/FTTR/NET 灯由上游 `zte-pon-tools`/`zte-fttrd` 及 LED 同步脚本驱动，PWM 灯 `led-pon` 由 `kmod-leds-pwm` 支持
- **Mesh 栈使用上游 zmesh**：`zmeshd 1.1.0-r44`、`zmesh-ctl`、`zmeshd-ir`、`luci-app-zmesh 1.1.0-r50`、`luci-i18n-zmesh-zh-cn`；启用 `CONFIG_ZMESH_BUILD_FULL`、`CONFIG_ZMESH_ENABLE_DLOPEN`、`CONFIG_ZMESH_ZTE_ROOMPON`。旧 `zte-meshd` / `luci-app-zte-mesh` 不再安装（源码仍留在树中，未删除）
- **Maofan 主题/应用 1.3.3**：`luci-theme-maofan`、`luci-app-maofan`、`maofan-data`、`maofan-stun 1.3.1`；默认主题为 Maofan，固件不再包含 Bootstrap/Design 主题；`snapshot.uc` 客户端信息同步兼容 `zmesh`（读取 `luci.zmesh get_dashboard` 拓扑与 `zmesh.client` 备注）
- **Prism**：`luci-app-prism 2.0.0-r32`，编译包仅保留上游默认模板，不包含个人订阅配置；不再内置 `mihomo-zte` 内核
- **包裁剪**：移除 `tcpdump` / `libpcap` / `libstdcpp` / `openssl-util` / `luci-theme-design` / `mihomo-zte` / `luci-app-zte-oc` / `luci-app-zte-ops` / `luci-app-zte-ip6-mtu` / `zte-loopd` / `zte-iptv-epg-shanghai` 等未使用项

已知差异/注意：

- 电源/无线互换映射对所有 `g7615v2` 生效，仅对应本机 BOM；其他未互换批次会相反
- 旧 `package/zte/zte-meshd` 与 `package/zte/luci-app-zte-mesh` 源码仍保留在树中供参考，但未被固件构建选中

## 上游同步记录（2026-12-28 ~ 2027-01-01，已合入 `88db977`）

上游已将默认分支从 `next` 切到 `master` 并重写历史（旧 `next` 不再存在）。本次按约定方式同步：取 `master` `88db977`（2027-01-01）完整树新建根提交，再重放 `v2.0` 本地补丁链；DTS/LED 等已被上游采纳的差异自动收敛，仅保留本地仍需的自定义。上游主要更新：

- **zmesh / zmesh-agent**：EasyMesh 4 地址 WDS/FDB、分频 5G/FT-SAE MDID、`#978` br-lan VLAN 归属保护（避免覆盖 IPTV A+B / fttr0）、`#976` `auto_adopt_fttr=0` 时仍保持 controller/FTTR yield、`#947/#948/#949` QSDK/QWRT 无线控制与 STA_CAPS/2PC/漫游 flush、`#969/#970` split-band 与 AC profile 编辑保留 guest/IoT、`#955` FTTR 回退匹配、`#942~#946` 多楼层/2.5D/覆盖热力图/SNR 遥测与前端 XSS 加固、`#965~#967` 楼层图拖动/选区/底噪修复
- **NNP / PON / FTTR**：NNP 统一到 ABI 2.4 并新增纯二层 PON/VLAN 桥接卸载（`30def2a`）、EPON LLID 0 保留（`9e4208a`、`e04eb53`）、XG-PON O4 超时与 O5 恢复（`a0d3930`、`4fc45f5`、`f7a927e`）、PPPoE 会话错误上报/XG-PON cold-boot OMCI IK（`ab52713`）、NNP v2.1 协调与 pipeline trace（`ede7060`）、FTTR FDB 合并/系统写入重试（`50b38dd`、`9270f4c`、`49bf2ac`、`eb692f0`）、`zte-nnp-wed` 吞吐与晚启动 TX ring 修复
- **G7615V2 与 ZTE 板级**：上游 `#841` 修复 G7615V2 电源/无线 LED 互换、WPS GPIO（`gpio0.6`）与 LED 功能（`1150500`）；`9df97ad` 为标准 G7615V2 profile 增加 USB RNDIS host 支持与 `zte-nnp-wed`/`zte-nnp-wed-diag`；其他板级包含 G7615AV5/G7615TV2 灯、G100L-CU、G301 FTTR、F7615TV3 4MiB、FXM6000 SPI-NAND 等
- **LED/主题默认值**：上游将 `99-zx279133-theme` 默认主题改为 Design，本地保留 Maofan 默认与 `maofan-v1` 标记；新增 `99-zte-leds-sync`、`20-zte-internet-led`、`20-zte-led-netdev` 与 `/etc/wps-led.sh`，本地 `zte-wlan-led` 已适配避免与其争抢 WPS 灯
- **无线/安全/OpenWrt 更新**：WOE RX reorder/WTBL 竞态/PS clamp 3s、hostapd FT-SAE CVE-2026-162448 热修复（`8b781af`）、FT RIC 响应修复、ACS 采样与 CAC 时间修复（`110fca8`）、wifi-scripts WDS 客户端 proxy ARP 修复（`4d7682e`）、dropbear ECC P-521、openssl/musl/mtd/umbim 维护更新
- **应用层**：IPTV `#749` IPoE IGMP 提示（`8b9a0a2`）、`/stream/` M3U 适配、`zte-iptv-msd` CPU 亲和性（`6561cdc`）、EPG 频道名补充（`2ba9677`）；prism 本地 DNS 策略/DNS 引用/TUN 遥测（`4d1db10`、`3433f4b`、`071fe86`）；SQM 应用限额与失败上报、`luci-app-zte-oc` CCI 保留/回滚（`58a34bf`、`0d72898`、`490058f`）

## 历史版本与发布（v1.0 / v1.1 / 20261225）

`v1.0` 代码线保存在分支 `v1.0`（远端 `origin/v1.0`），基于上游 `dcf957a0`，使用旧 `zte-meshd` + `luci-app-zte-mesh`：

- `03317793`：上游 `dcf957a0` 基线快照
- `d1816d7c`：叠加本地 `maofan-ledfix-20261225` 修复（旧版 LED 服务、`zte-meshd` + `luci-app-zte-mesh`、Maofan 主题、20261225 配置）
- `71896666`：移除 WOE 测试补丁
- `ca54f7b4` / `28d7d168`：配置与发布资产改用 `v1.0` 命名
- `2bd536c6`：主题设备显示修复，默认关闭版本更新提示
- `7e6d9f13`：补充 `v1.0.0` Release 说明
- `77f0cdcf`：启用 IPTV 专网，设备名称与 Mesh 组网对齐（`v1.1`）

已发布 Release：

- [`latest`](https://github.com/notCoder001/zwrt-g7615v2/releases/tag/latest)（`v1.1`，基于 `v1.0` 分支 `5dc9b691`）
  - 固件：`zwrt-zte_g7615v2-squashfs-sysupgrade-v1.1.bin`，20,029,715 字节，SHA256 `00ec0e4b3bc615b43b25788b90ee25f20a69a727cedee7e8f203243b02a2fbc7`
  - 内存引导：`zwrt-zte_g7615v2-initramfs-v1.1.itb`，19,106,300 字节，SHA256 `5f34977b77b7d81bbdc9ee7331359160c826201e3df443a4439030dae77f781a`
  - 校验：`sha256sums-v1.1.txt`、`manifest-v1.1.txt`；系统版本 `ZWRT 25.12-SNAPSHOT r0-7e6d9f13`
  - 在 `v1.0` 基础上启用 `luci-app-zte-iptv 2.0.0-r15`、`luci-i18n-zte-iptv-zh-cn`、`zte-iptv-msd 1.0.0-r6`、`zte-iptv-omcproxy 1.0.0-r5`，并合入设备名称与 Mesh 显示对齐修复
- [`v1.0.0`](https://github.com/notCoder001/zwrt-g7615v2/releases/tag/v1.0.0)（`v1.0`）
  - 固件：`zwrt-zte_g7615v2-squashfs-sysupgrade-v1.0.bin`，19,958,035 字节，SHA256 `181a06326d4818c9e7c035e0b90633915001fe98e6d2fd4723c009b995830632`
  - 内存引导：`zwrt-zte_g7615v2-initramfs-v1.0.itb`，19,040,636 字节，SHA256 `d1ebab94e79cf5a8535c71fded76b96be7cd7565e231e28d94dbf947afe4c9e0`
  - 校验：`sha256sums-v1.0.txt`、`manifest-v1.0.txt`；系统版本 `ZWRT 25.12-SNAPSHOT r0-28d7d168`
  - 配置/元数据：`configs/g7615v2-v1.0.config`、`configs/g7615v2-v1.0.buildinfo`
- [`v2026.12.25-g7615v2-maofan-ledfix`](https://github.com/notCoder001/zwrt-g7615v2/releases/tag/v2026.12.25-g7615v2-maofan-ledfix)（旧版 20261225，保留不覆盖）
  - 历史固件文件名：`zwrt-g7615v2-legacy-mesh-woeon-t3r77-v2serdes-maofan-ledfix-20261225-squashfs-sysupgrade.bin`，19,958,035 字节，SHA256 `a538577e9149ff021c0d547976a513706a627dfc1d357165fb0bec21599570c3`
  - 历史内存引导：`zwrt-zte-zx279133-zte_g7615v2-initramfs.itb`，19,039,880 字节，SHA256 `5731dec46b234916b00f1236206958348690d2ba3f130bcdce2c6c22fba2b15a`
  - 系统版本：`ZWRT 25.12-SNAPSHOT r0-dcf957a0`

## 上游提交与参考

| 项目 | 链接 / 提交 | 说明 |
| --- | --- | --- |
| 上游基线 | [`fxfall/ZWRT@88db977`](https://github.com/fxfall/ZWRT/commit/88db977) | 当前 v2.0 固件基础版本 |
| 上一版基线 | [`fxfall/ZWRT@dcf957a0`](https://github.com/fxfall/ZWRT/commit/dcf957a0) | v1.0 / v1.1 固件基础版本；v2.0 旧基线为 `c5764c3e` |
| Issue #414 | [`fxfall/ZWRT#414`](https://github.com/fxfall/ZWRT/issues/414) | G7615V2 DTS 灯位与 PCB 不符：电源/无线互换、WPS 双批次引脚、光接入/光下联缺失 |
| PR #583 | [`fxfall/ZWRT#583`](https://github.com/fxfall/ZWRT/pull/583) | 面板 LED 修复提交；上游已采纳 `a42384d7a5` 与 `#841`（含 power/wlan 互换、WPS `gpio0.6`、`led-fttr`、PWM LED 功能）；本地保留 `zte-wlan-led` 运行时灯光服务并去掉 `green:wlan` 的 `phy0tpt` 触发器 |
| PR #535 | [`fxfall/ZWRT#535`](https://github.com/fxfall/ZWRT/pull/535)，提交 `5b22dc72` | `zte-fttrd` 静态 DBA BWmap 恢复；当前 `zte-fttrd 1.0.0-r48` 已包含 |
| PR #564 | [`fxfall/ZWRT#564`](https://github.com/fxfall/ZWRT/pull/564)，提交 `8eead689` | `zte-fttrd` 单从猫 OMCI 连续超时自动激光重锁；当前 `zte-fttrd 1.0.0-r48` 已包含 |
| PR #558 | [`fxfall/ZWRT#558`](https://github.com/fxfall/ZWRT/pull/558)，提交 `5260e917` | `zte-fttrd` MIB sync 为 0 时避免重复 provision 的参考修复 |
| PR #496 | [`fxfall/ZWRT#496`](https://github.com/fxfall/ZWRT/pull/496)，提交 `d93574128d`、`48f5016fee` | G7615V2 下行 mini-OLT 1.244G FTTR receiver 打通 |
| Issue #323 | [`fxfall/ZWRT#323`](https://github.com/fxfall/ZWRT/issues/323) | G7615V2 下行 mini-OLT / FTTR / OMCI 问题与验证记录 |
| 主题来源 | [`huladabang/luci-theme-maofan`](https://github.com/huladabang/luci-theme-maofan) | Maofan 主题 1.3.3；本固件对其做了中兴 PON 与 G7615V2 页面适配 |


## FTTR 组网实现

```text
上行宽带
   │
   ▼
ZTE G7615V2（主猫 / 下行 mini-OLT）
   ├── LAN / WiFi：192.168.1.1/24
   │
   └── 下行光纤（GPON，直连约 9.4m）
          │
          ▼
      原厂 ZTE G1612（ONU / 从猫，纯光纤回传）
          ├── 管理地址：由主猫链路/DHCP 分配
          ├── 5G：ch48 / 160MHz（HE160 / 11ax）
```

- 主猫只走下行光纤纳管 G1612，主猫与从猫之间通过 `fttr0` 桥接；
- `zte-fttrd 1.0.0-r48` 使用 `urx_profile=native`、`dba_mode=static`；ONU 完成 `O3 → O4 → O5 ONLINE` 后由 OMCI 完成 provision（`uni=2 veip=1 tcont=0x8001`），进入 `OMCI_SYNCED`；
- Mesh/纳管栈使用上游 `zmesh`（`zmeshd` + `luci-app-zmesh`，启用 `ZMESH_ZTE_ROOMPON`），旧 `zte-meshd` + `luci-app-zte-mesh` 已停用并从镜像移除。

## 下行光链路打通（G7615V2 → G1612）

- 在 G7615V2 + 原厂 G1612（纯光纤直连约 9m，无分光器/衰减器）实测：
  - `O3 → O4 → O5 ONLINE`（EqD≈265188 bits）
  - 立即完成 `provisioned over OMCI (uni=2 veip=1 tcont=0x8001)`
  - `ubus call zte.fttr status`：`OMCI_SYNCED`、`online=true`、`online_count=1`
- 实测数据提交在上游 issue #323（评论 `7977204957`）；上游 PR #496 采用这组 1.244G receiver 参数；PR #535（静态 DBA BWmap 恢复）和 PR #564（单从猫 OMCI 超时自动激光重锁）已随上游基线进入当前 `zte-fttrd 1.0.0-r48`。

## 运行效果

| 项目 | 验证结果 |
| --- | --- |
| FTTR 状态 | `OMCI_SYNCED`、`online=true`、`online_count=1`；单从猫 OMCI 超时自动 relock 已实测恢复 |
| 从猫管理 | 纯光纤经 `fttr0` 可达，主猫 ping 约 1ms |
| 主猫 5G | 5G 160MHz，协商 2400M |
| 从猫 5G | `BandWidth=160MHz`、`Channel=48`、`Standard=ax`、`11axMode=1` |
| 面板 LED | 电源、无线、PON/LOS、宽带、光下联按当前 DTS/服务映射；WPS 灯在 zmesh 配对期间快闪 |

## 仓库说明

- 仓库仅通过 GitHub Release 提供二进制资产，不提交固件二进制到 Git；仓库跟踪完整源码、`README.md`、`configs/` 与发布工作流；`PROGRESS.md`、`RELEASE_NOTES.md`、构建与排查记录等仅本地保留。
- 设备密码、私钥、个人配置不进入仓库与固件镜像。

## 注意

- 主猫是家庭生产网络，刷机前请先备份配置。
