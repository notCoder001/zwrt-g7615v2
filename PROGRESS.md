# 进度记录

## 2026-12-20

- 主猫 G7615V2 刷入 ZWRT `r0-c0cdf5d`（`all-20261220-1826-c0cdf5d6`，内核 7.3.9）。
- 从猫 G1612 配为 AP 模式，关闭 DHCP，用于验证主从组网。
- 初步确认：新固件默认 FTTR 页面没有 Mesh 入口；上游已迁移到独立 `zmesh` 方案，`luci-app-zmesh` 未默认编入 G7615V2 profile。
- 排查 5G 160MHz 问题：SKY-AL00 在 HE160/VHT160 关联和上行正常，但 AP→手机下行全丢，HE80 正常；怀疑 `mt7915e` 的 `zte_woe_en` 硬件卸载 160MHz TX 路径，记录到 issue #411 草稿。

## 2026-12-21

- 补充 issue #323 的 G7615V2 实测数据：
  - 其他参与者使用光衰减器测试，衰减到约 -15.5/-18.3 dBm 仍未解决 OMCI；
  - 直连约 -4.4 dBm 时能进入 O5，但难再 O3→O4；
  - 上游确认 V2 native 仅写入 9 个 URX/DBA 寄存器中的 2 个，仍缺少 V2 原始基线；
  - 已上传原厂 PON/FTTR 驱动包 `G7615V2_orig_pon_fttr_from_backup.zip`。
- 发现并定位本批 G7615V2 LED GPIO 与丝印互换：
  - 电源灯应为 `gpio1.6`，无线灯应为 `gpio1.13`，WPS 为 `gpio0.5`；
  - 旧固件下临时用 `/etc/init.d/ledswap` 对调：物理电源灯常亮、物理无线灯随 Wi-Fi 流量闪烁；
  - 发布 issue #414 评论：`https://github.com/fxfall/ZWRT/issues/414#issuecomment-7931510055`。
- 调研 FerroOS 4（`Heroicus/ZWRT-G100S-17N3`）页面设计：
  - 纯 Rust `ferro-apid` + 零依赖静态前端 `/www/ferro`；
  - 仅支持 G100S/G100P，不能直接刷 G7615V2；
  - 结论：只借鉴页面设计，底层保持 ZWRT 主线，待上游问题稳定后再做轻量适配。

## 2026-12-22

- 确认 issue #359：旧版 `r0-f3f64be` 下 G7615V2 有线回传纳管 G1612 成功；新固件需要自行编入 `luci-app-zmesh`。
- 确认本定制跟踪上游 `fxfall/ZWRT` 的 **`next` 分支**：
  - 组件基点提交：`dcf957a0c4ac58f89c193d1875f49a79512166b2`
  - 时间：`2026-12-22 00:01:30 +0800`
  - 标题：`zmesh: prevent 5G open WSC password leak and support split-band in TPDS (#386)`
- dev2（`192.168.1.18`，2 vCPU / 7.2 GiB RAM）准备完成：
  - shallow clone ZWRT `next` 到 `/root/zwrt-build/ZWRT`，detached HEAD 停在上述提交；
  - 安装 openEuler 构建依赖，`make prereq` RC=0；
  - `./scripts/feeds update -a && ./scripts/feeds install -a`，feed 包 1991 个；
  - `make download -j2` RC=0；
  - `.config` 配置 G7615V2 目标、基础包和 `luci-app-zmesh=y`，`make defconfig` RC=0。
- 修改并保存源码补丁：
  - DTS LED GPIO 交换（4 行）；
  - `zte_g7615v2.mk` 追加 `luci-app-zmesh`。
- 解决 root 下构建 `tools/tar` 配置失败：设置 `FORCE_UNSAFE_CONFIGURE=1`。
- 启动首次全量构建：`screen -dmS zwrt`，日志 `/tmp/build.log`，退出码 `/tmp/build.rc`。
  - 已通过 tools 阶段和交叉工具链 GCC 阶段；
  - 进入 host-compile 包阶段，日志无错误；
  - 根分区使用约 15G / 44G。
- 主猫温度观察：
  - 停止 `prism` 前 SoC 温度约 64.5–64.8°C，负载约 0.12，`mihomo` 约 9% CPU；
  - 停止 `prism` 观察约 3 分钟，负载降至 0.02，温度仍约 64.6°C；
  - 结论：温度升高与 `prism`/包数量无明显关系，更可能是 Wi-Fi/PON 发热或散热环境；
  - 后续为访问 GitHub 临时重新启动 `prism`。
- 用户新增/确认要求：
  - 最终固件加入 `luci-app-prism`；
  - 不加入 EasyTier；
  - 把物理无线灯改为常亮（DTS 去掉 `phy0tpt`，默认常亮）；
  - 下一版再做单机型精简包集（优先清理 `prplmesh`/`prplmesh-helper` 等）。
- 11:05 首轮全量编译完成，产出 `squashfs-sysupgrade.bin`（约 23.1 MB）和 `initramfs.itb`（约 21.8 MB）。
- 11:18 启动第二轮增量重编（`screen zwrt2`）：启用 `luci-app-prism`，`led-wlan` 改为 `default-on` / `default-state = "on"`，当前编译 `target/linux` 内核/设备树。
- 创建 GitHub 私有仓库并提交本记录；后续通过 dev2 的 `/root/zwrt-notes` 使用部署密钥走 SSH 443 `git push` 同步。

- 11:43 新 zmesh 版增量编译完成：`squashfs-sysupgrade.bin` 23,204,114 字节，sha256 `24fc9c8bac074e73c2ebf1014a0a323a280f4b9471b7d625e17a56ee6dded189`；manifest 299 包，包含 `luci-app-prism`、`luci-app-zmesh`、`zmeshd`、`zmeshd-ir`、`zmesh-ctl`；无 EasyTier；DTB 确认 LED 引脚与无线灯常亮修改生效。
- 检查上游 `next` 最新提交 `2d22e28869`（相对 `dcf957a0` 新增 6 个提交）：没有修复 #414 LED、#411 160MHz、#323 G7615V2 O5/OMCI 或 zmesh 有线纳管；新增内容为 zmesh aarch64 编译修复、`zmesh-agent` 状态处理、`zte-pon-tools` FTTR 事件/OMCI 处理、SQM-NPU。暂不追。
- 为恢复原厂 G1612 网线纳管，额外编译「旧 meshd 有线纳管版」：
  - 从 `f3f64be1659b6ea7fbb8771d9f4ba053ed55b116` 恢复 `package/zte/zte-meshd` 和 `package/zte/luci-app-zte-mesh`；
  - `zte_g7615v2.mk` 改回 `zte-meshd` + `luci-app-zte-mesh`，移除新 `luci-app-zmesh` 与 `ZTE_WIFI_MESH_PACKAGES`；
  - `.config` 启用 `luci-app-prism`、`zte-meshd`、`luci-app-zte-mesh`，禁用 zmesh/prplmesh 相关包；
  - 13:19 构建完成，退出码 0；`squashfs-sysupgrade.bin` 19,794,195 字节，sha256 `45b11c80c5649c76a9ac0582c732f5b7952753fa8bc173e51d08cf1b10120318`；manifest 295 包，包含 `zte-meshd`、`luci-app-zte-mesh`、`luci-app-prism`；不含新 zmesh/prplmesh；
  - 新 zmesh 版与旧 meshd 版产物分别保存在 dev2 `/root/zwrt-build/output-new-zmesh-dcf957a0/` 与 `/root/zwrt-build/output-legacy-mesh-dcf957a0/`。
- 详细记录见 `legacy-mesh-build.md`。

## 待办

- [ ] 刷入新 zmesh 版或旧 meshd 版前，先备份当前主猫配置
- [ ] 刷入旧 meshd 版并验证：网线回传纳管原厂 G1612、无缝漫游、无线灯常亮
- [ ] 刷入新 zmesh 版验证：Mesh Network 页面、被动有线 AP 展示、prism、LED
- [ ] 做 G7615V2 单机型精简包集（下一版），去掉不用的 prplmesh/zmesh 等
- [ ] 继续跟踪 issue #411（160MHz/WOE）、#323（PON/OMCI）与 #414（LED）
- [ ] 后续将两版固件上传 GitHub Releases（仓库不直接提交二进制）

## 2026-12-22 WOE HE160 隔离测试

- 新增 `package/kernel/mt76/patches/201-zte-mt7915-woe-rx-ba-cap.patch`：给 `mt7915e` 增加 `zte_woe_rx_ba128` 模块参数，在 WOE 开启时把 `hw->max_rx_aggregation_subframes` 从 256 降到 128，用于区分 256 双槽 BA 与 WOE TX/PPDU TXS 路径问题。
- 测试固件保持旧 `zte-meshd` 基线 `dcf957a0`，保留 `luci-app-prism`、LED 修复、无线灯常亮，不加入 EasyTier；`zte_woe_en=1`、`zte_woe_rx_ba128` 默认 true，且 `/etc/modules.d/mt7915e` 写入 `mt7915e zte_woe_en=1 zte_woe_rx_ba128=1`，避免 sysupgrade 保留旧 `modules.d` 导致参数不生效。
- 构建完成：`squashfs-sysupgrade.bin` 19,794,195 字节，sha256 `2ef1a97f2a2e4968054fee97155a6fecf07251c19458361381b34ee642dc21d0`；initramfs sha256 `7c98586b1a189dc5f8dfaaa0ed3ce1605b7c06c112ca3453f04a8d637c53e9c5`。
- 产物保留：dev2 `/root/zwrt-build/output-legacy-mesh-woe128-dcf957a0/`；本机 `firmware-builds/legacy-mesh-woe128-dcf957a0/`。旧 `legacy-mesh-dcf957a0` 与 `legacy-mesh-woeoff-dcf957a0` 未覆盖。
- 待验证：刷入主猫后确认 `/sys/module/mt7915e/parameters/zte_woe_rx_ba128=Y`，在 5G HE160 做单流/并发压测，对比旧 WOE=Y 的 30.7% 并发丢包。

### 128 窗口 A/B 实测结果

- 已刷入主猫并确认 `zte_woe_en=Y`、`zte_woe_rx_ba128=Y`，无线配置保留。
- HE160 单流：手机 `SKY-AL00` 20/20，0% 丢包，平均约 156ms，最高约 553ms，延迟仍明显偏高。
- HE160 并发（10 路 × 15 包，150 包）：
  - 第一轮收到 117/150，丢包 22.0%，单流丢包 0%/13%/0%/46%/0%/40%/6%/26%/53%/33%；
  - 第二轮收到 122/150，丢包 18.7%，单流丢包 0%/53%/13%/33%/26%/20%/0%/33%/0%/6%；
  - 合计 239/300，约 20.3% 丢包；`tx retries` 167→283，`tx failed` 168→284。
- 结论：128 窗口把并发丢包从约 30.7% 降到约 20%，但未根治，且 `reorder` 显示 `dual=0`，可排除“仅 256 双槽 BA 生命周期”作为唯一根因；剩余问题更偏向 WOE 在 160MHz 的 TX 描述符 / PPDU TXS 快路径。
- 测试后已将 5G 恢复 `HE80 / channel 36`，手机 ping 5/5 正常。

## 2026-12-22 HE160 复查：旧“并发丢包”结论作废，空闲延迟非 WOE 问题

- **旧结论修正**：此前“10 路并发 ping 丢包 30.7%，128 窗口降到 20%”的压测是从主猫本地发起的。复查发现主猫本地 10 路并发 ping 即使目标是有线 dev2（192.168.1.18）也会自身丢包约 10%；主猫 5 路 ping 手机 0%，6 路开始少量丢包。因此旧并发丢包数据属测试伪影，128 窗口 A/B 的结论作废，不能作为 WOE 根因证据。后续压测统一从有线 dev2 发起。
- **HE160 活跃手机实测（现固件 `r0-dcf957a0`，`zte_woe_en=Y`、`zte_woe_rx_ba128=Y`，5G HE160 / ch36）**：
  - 小包 `ping -c 30 -i 0.2`：手机活跃后 0–6.7% 丢包，avg 4–7ms。
  - 大包单流 `ping -s 1400 -c 100 -i 0.02`：100/100，0% 丢包，avg 7.4ms，max 46ms。
  - 大包 5 路并发（5×100）：500/500，0% 丢包，avg 7–17ms。
  - 结论：当前固件在手机活跃时 HE160 没有可复现的丢包/高重传；issue #411 所述的 HE160 下行 100% 失败未复现。
- **低延迟/高延迟来自手机空闲省电，不是 WOE**：
  - 手机静置 20s 后 10×1s ping：10/10、0% 丢包，但 RTT avg 136ms / max 443ms；手机活跃后立即回到 4–7ms。`inactive time: 0 ms` 在 WOE 下不可信（WOE 会伪造 TX status 刷新 `last_ack`）。
  - 通过“不重启主猫”做了 WOE on/off 对照：备份 `/etc/modules.d/mt7915e` → 临时改为 `mt7915e zte_woe_en=0 zte_woe_rx_ba128=1` → `wifi down` → `rmmod mt7915e mt76_connac_lib mt76` → `/sbin/kmodloader` → `wifi up`。确认 `zte_woe_en=N`、无 “ZTE WOE 0-CPU offload armed” 日志后，HE160 静置 15s 的 10×1s ping 仍为 9/10（10% 丢包）、avg 118ms / max 324ms；大包单流 97/100（3% 丢包，max 129ms）。关闭 WOE 后空闲延迟/丢包依旧，证明这是手机 Wi-Fi 省电/DTIM 行为，不是 WOE 导致。
  - 注意：`modprobe mt7915e` 不读取 `/etc/modules.d/mt7915e` 中的模块参数，手动重载需用 `/sbin/kmodloader`（或 `insmod` 直接传参）；`zte_woe_en` 为 0444 只读，不能 sysfs 运行中切换。重载后 phy 编号会递增（`phy1-ap0` → `phy3-ap0` → `phy5-ap0` → `phy7-ap0`），SSID/配置不变，重启后恢复。
  - 测试后已恢复 `/etc/modules.d/mt7915e` 为 `mt7915e zte_woe_en=1 zte_woe_rx_ba128=1`，重载确认 `zte_woe_en=Y`、WOE armed，5G 保持 HE160 / ch36。
- **速率显示异常是上报假象**：HE160 下 `iw station dump` 会显示 `117.0 MBit/s VHT-MCS 0 160MHz VHT-NSS 2` 或 `87.9 VHT-MCS 0 80MHz VHT-NSS 3` 等异常值；活跃后会跳到 VHT-MCS5/6 936–1053Mbps。WOE 下 TX status 为伪造/缺失，hostapd 的 last_rate 可能停留在 MCS0，不能把 tx bitrate 当实际速率或失败判据。
- **当前测试手机不是 HE 关联**：手机 `SKY-AL00`（`b2:7d:b8:54:a8:e4`）debugfs `he_capa=HE not supported`、`vht_capa` 支持 160MHz，HE160 AP 下实际按 VHT 160 关联（`rx bitrate 780 VHT-MCS4 160MHz`）。因此 issue #411 的 HE 关联下 `HE-MCS 0 HE-NSS 3`、下行全丢仍未真正复现；要验证 HE160 需确认手机 Wi-Fi 6 开关/型号，或换一台支持 HE160 的终端（如 iPhone 160MHz）。
- **待定**：`201-zte-mt7915-woe-rx-ba-cap.patch`（`zte_woe_rx_ba128`）当前手机 RX BA=64、`dual=0`，无明显作用；是否保留待定。`gte_woe_ba_delete()` 的潜在 `dual_slot` 槽位泄漏仍存在（当前未触发）。

## 2026-12-23 从猫原厂 G1612 5G 160MHz / WiFi6 2400 恢复

- 当前主猫固件为 `legacy-mesh-woeoff-dcf957a0`（基线 `r0-dcf957a0`，WOE off，保留 `luci-app-prism`、LED 修复、无线灯常亮）。
- 原厂 G1612 有 8080 隐藏管理页 `http://192.168.1.2:8080/`，用 `useradmin` 登录即可进入，不是独立超管账号；其中 5G 高级页 `getpage.gch?pid=1002&nextpage=net_11n_conf_t2.gch` 提供“频宽”选项（20/40/80/160MHz）。
- 通过 8080 隐藏页提交需按页面 JS 逻辑：`IF_ACTION=apply`、`IF_CONFIGTAG=Y`，其余 `CONFIG_PARA` 按 `HiddenParaInit` 置 `NULL` 后填写可见项（本次 `BandWidth=160MHz`、`Channel=48`、`AutoChannelEnabled=0`、`SGIType=1` 等），请求体继续使用 RSA+AES 编码。**缺少 `IF_CONFIGTAG=Y` 时页面会显示 `SUCC`，但无线配置实际不变**。
- **判断实际频宽不能只看 `iw` 的 `channel width: 1 (80 MHz)`**：`channel width: 1 (80 MHz) + center freq segment 1: 42 + center freq segment 2: 50` 是 Linux/mac80211 对 **160MHz 的兼容编码**（mac80211 `util.c` 明确将 160MHz 转成该格式）；`center freq segment 2: 0` 才是真 80MHz。此前将 160MHz 误判为 80MHz 的结论已作废。
- 已通过 8080 隐藏页将 G1612 5G 重新提交为 `BandWidth=160MHz`、`Channel=48` 并触发无线重启；确认从猫 5G 为 ch48/160MHz，HE160/2×2/1024-QAM 能力正常；手机 `SKY-AL00` 重新连接从猫后协商为 **WiFi6 HE160 2400Mbps**（此前 1700 是回退到 VHT160=1733Mbps，不是频宽掉到 80MHz）。
- 诱因与复发条件：此前主猫 `zte-meshd` 曾对 G1612 执行 `channel_sel ... bandwidth=80` 调试下发；临时 `zte_mesh.node_a0107781b2f8` 覆盖已删除。当前从猫本地配置已保存为 160MHz，正常重启预计保持；**若以后再次通过 `zte-meshd`/1905 下发 `bandwidth=80`（含 node override 的 `band_5g_htmode=HE80`），或从猫复位后重新被控制器按 80MHz 配网，问题可能复现**，届时优先检查从猫 8080 隐藏页 `BandWidth`/`Channel` 及主猫是否有 node override。
- 从猫 8080 多次错误登录会触发“延时校验”临时锁定；80 端口后台无频宽配置项。

## 2026-12-23 固件包清理、保留包与上游跟踪

- 本机 `firmware-builds/` 清理后仅保留 2 个 `squashfs-sysupgrade.bin`：
  - `legacy-mesh-woeoff-dcf957a0`：19,794,195 字节，sha256 `cfc09e4a2008e357bd98e8b8205894097d494f49f3d0963687b22823b94bfd0c`；当前主猫运行包，基于 `r0-dcf957a0`，旧 `zte-meshd` 有线纳管，`zte_woe_en=0`，包含 `luci-app-prism`、DTS LED 修复、无线灯常亮，无 EasyTier。
  - `legacy-mesh-dcf957a0`：19,794,195 字节，sha256 `45b11c80c5649c76a9ac0582c732f5b7952753fa8bc173e51d08cf1b10120318`；旧 `zte-meshd` 有线纳管基础包，WOE 默认开启，其余定制与当前包一致。
- 新 zmesh、WOE 128 窗口等测试包已不作为保留包；仓库只记录校验和与结论，不提交固件二进制。
- 原厂 G1612 保持 `ch48 / 160MHz`，手机连接从猫协商 WiFi6 HE160 2400Mbps；重启从猫后配置仍保持，主猫 ping 从猫约 1–2ms，当前主从组网正常。
- 上游 `fxfall/ZWRT` `next` 已检查到 `e715f825e0`（相对基线 `dcf957a0` 新增多项提交）：
  - 仍没有修复 #411（G7615V2 5G 160MHz/WOE）、#414（G7615V2 LED GPIO）、#323（G7615V2 下行 mini-OLT O5/OMCI）的提交；
  - `e715f825e0`、`51669c900c` 等只针对新 `zmesh` 栈，不影响当前旧 `zte-meshd` 固件；
  - `7de14a2cae` 带来 Prism v3.0 / `luci-app-prism` 更新，留待后续重编评估；
  - `94fd828ef0` 为 FTTR SDT 0x0c ZCAM 行修复，当前有线 AP 回传场景不依赖。
- Issue 回复跟踪：
  - #411 仍 open、0 评论，上游未回复/未修复；
  - #414 仍 open，只有用户补充实测，维护者未合并 DTS 修复；
  - #323 仍 open，`vhu231` 12-22 20:03 判断问题更可能在 G7615V2 进 O5 后的稳态上行接收，下一步仅建议把 `t3_ranged` 改为 `0x77` 实验，尚无确认修复；
  - #386 已关闭，分频 WSC 修复属于新 `zmesh`。
- 决定暂不继续测试 #323：当前是原厂 G1612 有线回传/AP 场景，不依赖下行 mini-OLT；该问题仍属探索性实验，需要重编并刷测试固件，存在主猫断网/回退成本。若以后确实要接普通 GPON 从猫或主动帮上游定位，再单独编测试包，只做 `t3_ranged=0x77` 单变量验证，不覆盖现有两个保留包。
- 已通过 GitHub Actions 将两个保留包上传到 GitHub Release：`https://github.com/notCoder001/zwrt-g7615v2/releases/tag/v2026.12.23-g7615v2-legacy-mesh`。
  - 资产：`zwrt-g7615v2-legacy-mesh-woeoff-dcf957a0-squashfs-sysupgrade.bin`（sha256 `cfc09e4a...`）、`zwrt-g7615v2-legacy-mesh-dcf957a0-squashfs-sysupgrade.bin`（sha256 `45b11c80...`）以及对应 `sha256sums-*.txt`。
  - 上传后核对 GitHub 返回的资产 SHA256 与本机一致；临时发布分支和暂存目录已删除，主分支未提交固件二进制。

### 2026-12-23 t3_ranged=0x77 实验包（#323）

- 根据 `vhu231` 12-22 的建议：G7615V2 进入 O5 后的稳态上行接收是主要怀疑点，下一步只做 `t3_preranged=0x77`、`t3_ranged=0x77` 单变量实验。
- 当前 `dcf957a0` 的 `zte-fttrd` 没有 T3 UCI 选项；补丁新增 `zte_fttr.global.t3_preranged` / `t3_ranged` 解析（有效范围 1–255），实验包代码默认值设为 `0x77`，默认配置也写入 `0x77`，运行时可用 `uci set` 覆盖，并在启动日志打印实际值。
- 基于当前主猫 `legacy-mesh-woeoff-dcf957a0` 状态构建：旧 `zte-meshd` 有线纳管、WOE off、`luci-app-prism`、DTS LED 修复和无线灯常亮，不含 EasyTier。
- 构建完成：`squashfs-sysupgrade.bin` 19,794,195 字节，sha256 `3c2ffe2523e66659f79517362bf017465158ca65740777c09975ccb02de6e3f5`；initramfs sha256 `84e19dd370fb959e9f2211b5d743367415b0ce8d7738eb38fd60614e2387c70c`。
- 产物位置：dev2 `/root/zwrt-build/output-legacy-mesh-woeoff-t3r77-dcf957a0/`；本机 `firmware-builds/legacy-mesh-woeoff-t3r77-dcf957a0/`；补丁 `g7615v2-t3-ranged-test.patch`。
- 核验：rootfs 默认 `/etc/config/zte_fttr` 已含 `t3_preranged='0x77'`、`t3_ranged='0x77'`；编译出的 `zte-fttrd` 包含 `Type3 preamble preranged=... ranged=...` 日志串；现有两个稳定包未覆盖。
- 待验证：刷入实验包后先确认 `uci get zte_fttr.global.t3_preranged/t3_ranged` 和 `zte-fttrd` 日志，再接光纤测试 O5/OMCI 与 0x030282/0x0302a1/0x0302a2 等计数；若连 O5 都进不了，先把 `t3_ranged` 改回 `0x20`（或重刷稳定包）。
- 2026-12-23 09:06 已备份主猫配置并刷入实验包；09:09 重启恢复 SSH。确认 `r0-dcf957a0` 下 `/usr/sbin/zte-fttrd` 包含 `Type3 preamble preranged=... ranged=...` 日志串，并写入 `zte_fttr.global.t3_preranged='0x77'`、`t3_ranged='0x77'`。`zte_fttr.enabled` 仍为 `0`，暂未启用 mini-OLT；主猫 2.4G/5G AP 和 LAN 均正常。稳定包未覆盖。
- 2026-12-23 09:10 用户插上主猫/从猫光纤后，FTTR 启动，但原实验包日志为 `upstream RX 1.244G, 2x oversampled (serdes=0x60002200)`，ONU 列表为空：该包内核未包含 #275 的 V2 15 字 SerDes 表。
- 2026-12-23 补入 V2 SerDes：`433-mfd-zx279201.patch` 增加 `zx201_pon_gpon_profile_v2`（15 字，`0x06004c=0x62002200`），仅当 DTS 带 `zte,pon-serdes-profile-v2` 时在通用 profile 上覆盖；`zx279133-zte-g7615v2.dts` 的 `zx279201` 节点增加该属性。注意同步更新了 433 新文件 hunk 行数（`+1,1421` -> `+1,1449`），否则会截断源文件尾部。补丁存档 `g7615v2-v2-serdes-build.patch`。
- 基于旧 `zte-meshd` 的 `legacy-mesh-woeoff-t3r77` 重编完成：`squashfs-sysupgrade.bin` 19,794,195 字节，sha256 `5fea46ec68614a5ca19661cdd84f55af20487e79b35b715e4ce35cde6c5b5df9`；initramfs sha256 `53b0182f6a42f964e097aaf0ba905848e481d82ae8f3bc4b33cd2c5a10ea2937`；产物目录 `firmware-builds/legacy-mesh-woeoff-t3r77-v2serdes-dcf957a0/`，dev2 `/root/zwrt-build/output-legacy-mesh-woeoff-t3r77-v2serdes-dcf957a0/`。rootfs 的 `zx279201.ko` 与 DTB 已确认含 V2 改动，模块 sha256 `11228a17991bb3a90e27ff3551acd129e06794ea62878ed91de7806fec39986a`。
- 2026-12-23 09:46 备份配置后刷入主猫（`backups/backup-before-v2serdes.tar.gz`），09:49 恢复 SSH；配置保留 `enabled=1`、`t3_preranged/t3_ranged='0x77'`。主猫模块 sha256 与构建产物一致，日志出现 `upstream RX 1.244G native (serdes=0x62002200)`，ONU `413031307781B2F8` 可 `O3->O4->O5 ONLINE`（EqD≈265188 bits，约 9m）；但随后仍 `OMCI timeout in phase 1 step 0`、重试、30s 后 offline 再重新上 O5。说明 V2 SerDes + t3r77 已解决发现/O5 前问题，剩余问题收敛到 O5 后 OMCI/稳态上行阶段，与 #323 当前描述一致。

### 2026-12-23 #323 O5 稳态 URX 采样与原厂 V2 寄存器真值反译

- O5 稳态采样（10:00:59–10:01:03，三组采样间隔约 3–4 秒）：`0x030401` `0x0004f79c -> 0x000537bd -> 0x00057839`（ΔF≈16417/16508）；`0x030283` `0x000090ea -> 0x0000d142 -> 0x000011ca`（16 位回绕，Δ≈16456/16520≈F）；`0x0302a1/0x0302a2/0x030235/0x030233/0x030282/0x030270` 基本不变；`0x030224=0x0029ffff`、`0x030225=0x90228300`。按 vhu231 判读表属于“只有 0x030283≈F：有光但不能定界，加长前导无效”，重点转向稳态接收窗口/复位寄存器。拔掉光纤后的确认已完成（10:21:46–10:21:49，两次间隔 3 秒）：`0x030401` `0x009d3667 -> 0x009d954b`（自由计数继续增长，Δ≈24316），`0x030283` `0x0000d862 -> 0x0000d862`（停涨），`0x0302a1=0x413`、`0x0302a2=0x412`、`0x030235=1`、`0x030233=0x3ad`、`0x030282=0x3b9` 均不变；确认有光时 `0x030283≈F` 确实由光链路输入产生，不是内部误计。
- 原厂 `xpondrvARM32.bin` 反译结果（G7615V2：`g_miniolt_pontype==49` GPON + FPP `Get_Chip_Name()==2`）：
  - `0x03004a` xgpon_sel（reg id 810）：先读后写，置 `oversampling_sel(bit11)=1`、`gpon_sym_sel(bit10)=1`，保留其它位。主猫当前 `0x00000254`，按原厂应为 `0x00000e54`。
  - `0x030224` wincfg：原厂 pontype49 专用值 `0x3f173019`（delwin_sym=63, onethr_waitwin_sym=23, delwin=48, waitwin=25）；当前我们 native 路径写 `0x2f29ffff`，回读只有 `0x0029ffff`（最高字节未写入）。
  - `0x030225` ponrst：原厂 FPP 路径值 `0x142ca637`（bcdr_pol=0, bcdr_wid=2, r_rst_opt_start=1, r_rst_opt_sd=0, pulse=0, bcdr_pretm=44, opt_pol=1, opt_wid=4, bcdr_sel=1, ed_sel=1, opt_sd_pol=0, opt_pretm=55）；若 XPP/chip_name=1 则为 `0x142ca737`。当前我们 native 路径为 `0x90228300`。
  - `0x030290` opt_rstcfg（reg id 1382）：原厂写 `0x000d0034`（urx2urc_snrg_len=13, urx_opt_pretm=52）；当前主猫为 0（native 路径未写）。
  - `0x030291` bcdr_hard_rstcfg（reg id 1383）：原厂写 `0x0000142f`（bcdr_pol=1, bcdr_wid=4, bcdr_pretm=47）；当前主猫为 0。
  - `0x030292` bcdr_hard_setcfg：原厂该路径不写；描述符默认 1/2/0xa6 即 `0x000012a6`（旧 oversampled 列表里的 `0x00001430` 需复核，不建议继续写）。
  - `0x030251` pon_201（reg id 1362）：原厂读改写 bit18（`urx2urc_sym_mode_sel`），`bwmap_gran=2` 时置 1，仅改这一个字段；当前主猫为 0。
- 结论：V2 原厂不是用我们 native 路径的 `0x2f29ffff/0x90228300`，而是 pontype49+FPP 这一组真值；且原厂会同步置 `0x03004a[11:10]=11` 并设置 `0x030290/0x030291`。下一步建议按原厂真值做单包实验。
- 已按原厂真值构建并刷入实验包 `legacy-mesh-woeoff-t3r77-v2serdes-stockurx-dcf957a0`：sysupgrade 19,794,195 字节，sha256 `33e3795d880eb376475c50e38877b815224360ac27775815616afa1207152198`；产物在 `firmware-builds/legacy-mesh-woeoff-t3r77-v2serdes-stockurx-dcf957a0/`，`zte-fttrd` sha256 `edf2dcf08a0f26c336476e07e847c7ec3fc3e1c501aeb94ca80d48a00692915e`。
- 刷机后主猫恢复 SSH，日志：`upstream RX 1.244G native (serdes=0x62002200), stock V2 GPON URX`；O5 后立即 `provisioned over OMCI (uni=2 veip=1 tcont=0x8001)`，`ubus call zte.fttr status` 显示 ONU `state: OMCI_SYNCED`、online=true、uptime_s≈386，无 OMCI timeout/offline/retry 循环；`0x0302a1=0x21ae`、`0x0302a2=0x1102`，稳态上行分配计数已增长；`ping 192.168.1.2` 通（约 1ms）。#323 的 O5 后 OMCI 卡死问题已由这组原厂 URX 参数解决。
- 寄存器回读观察：`0x030225 = 0x142ca637` 完全生效；`0x030224 = 0x00173019`（`delwin_sym` 高字节仍被硬件清零，但其余字段已生效）；`0x03004a` 仍读 `0x00000254`、`0x030290/291/251` 读 0（可能该读回路径/硬件门控或写入顺序不影响结果，待后续确认）。

## 2026-12-23 光纤组网收尾、#323 上游回复与 5G 代际复查

- 当前主猫运行 `legacy-mesh-woeoff-t3r77-v2serdes-stockurx-dcf957a0`（`r0-dcf957a0` + V2 SerDes + t3ranged 0x77 + 原厂 V2 URX 真值）；从猫 G1612 走下行光纤 OMCI 纳管：
  - `ubus call zte.fttr status`：`state=OMCI_SYNCED`、`online=true`、`online_count=1`，连续在线超过 20 分钟无 OMCI timeout/offline/retry。
  - 从猫当前 DHCP 地址为 `192.168.1.236`（原 `192.168.1.2` 已失效），`ping` 约 0.95ms；`bridge fdb` 显示从猫 MAC 在 `fttr0`。
  - 光路提醒：从猫收光 `-6.4 dBm` 偏强（系统阈值 `-8~-6` warn、`> -6` err），主猫下行发光约 `-2.4 dBm`、从猫上行发光约 `-2.0 dBm`、距离约 9.4m，中间无分光器/衰减器；当前只预警不影响链路。长期可在下行光纤串 3~5 dB 衰减器或 1:2 分光器（约 3.5 dB），目标收光 `-9~-12 dBm`；不要加 10 dB 以上以免吃掉上行余量。
- 有线 mesh 清理：
  - 删除 `zte_mesh` 的 `enr_a0107781b2f8` 与 `alias_b27db854a8e4.pinned_node` 后，仅 `reload` 会被 daemon 用内存旧配置把 `enrolled` 写回；改为 `/etc/init.d/zte-meshd restart` 后保持清除，等待后未再写回（删除前有 `/tmp/zte_mesh.bak*`）。
  - `zte-meshd` 不能整体停用：主猫 `wireless.zmesh_ap_radio0/1` 是 `zmesh_managed=1`，`--teardown` 会删除无线接口；它仍负责主猫/从猫 WiFi 同步与漫游。
  - G1612 同时接光纤和 LAN 网线会引发环路：主猫日志大量 `br-lan: received packet on lan3/fttr0 with own address as source address (addr:a2:10:77:73:49:ea)`，从猫 IP 变动/不可达；用户拔掉从猫网线后 10:42:09 起不再出现 `own address`，FTTR 保持 `OMCI_SYNCED`，从猫 `192.168.1.236` ping 通。
  - `ubus call zte.mesh status` 中同时有 `a0107781b2f8`（`zte-1905`）和 `fttr-413031307781b2f8`（`fttr-omci`）两个视图，`backhaul_type` 均为 `fttr`；1905 视图用于 WiFi 同步/漫游，不是有线组网。
  - 主猫 `zte_mesh.global.backhaul_mode='wired'` 在 UI 中表示“仅使用有线/光纤回程”，保持不改。
- #323 上游回复：
  - 已用用户登录的 Edge 在 `fxfall/ZWRT#323` 以 `notCoder001` 发表回复，内容为原厂 V2 GPON URX 真值、寄存器顺序/值、核心代码和验证结果；草稿存 `issue-323-g7615v2-stock-urx-success.md`。
  - 回复核心：pontype49+FPP 路径 `0x03004a |= 0xc00`、`0x030224=0x3f173019`、`0x030290=0x000d0034`、`0x030291=0x0000142f`、`0x030225=0x142ca637`、`0x030251 |= 1<<18`；`0x030292` 不写；改完 OMCI phase 1 不再超时。
- 上游合并判断：
  - 暂不并入上游 `next`：上游当前仍无 #323/#411/#414 修复，最新组网界面属于新 `zmesh` 栈，并入会替换已验证可用的旧 `zte-meshd` + 光纤 G1612 组合。
  - 上游界面的“1:4 分光器”是光路拓扑/预算估算参数，不会实际降低光功率；我们场景是直连，实测 `-6.4 dBm` 偏高属物理正常，要降功率需物理加衰减器/分光器。
  - 待上游合入 #323 或确实需要新 `zmesh` 功能时再基于最新上游重做合并；当前保留 `dcf957a0` 本地补丁方案。
- 5G WiFi 代际复查：
  - 用户反馈全光组网后手机又显示 WiFi5。检查 G1612 8080 隐藏页仍为 `BandWidth=160MHz`、`Channel=48`、`Standard=ax`、`11axMode=1`、`BandWidth` 配置持久化；重新提交 5G 160MHz/ch48 返回 `IF_ERRORSTR=SUCC`。
  - 抓从猫 5G beacon：主信道 48、VHT operation segment1=42/segment2=50（160MHz 兼容编码）、VHT 160 支持、HE Operation 存在、HE RX/TX MCS 160 支持 2 streams，说明从猫实际仍在发 HE160。
  - 主猫 `zte.mesh status` 中从猫 `radio5g.htmode` 显示 `HE20` 是 `zte-meshd` 的解析/显示问题：1905 上报的 `bw_mhz=20` 被直接当 MHz，主猫本地 160MHz 客户端也会被显示 `bw_mhz=20`；不是实际频宽。
  - 手机 `SKY-AL00` 之前挂在 G1612 时 `wifi_gen=5`；踢掉重连后连到主猫，`iw station dump` 为 `160MHz HE-MCS 11 HE-NSS 1`，`tx 1201 / rx 865 Mbps`，mesh 状态 `wifi_gen=6`，确认手机可正常 WiFi6。
  - 在 `zte_mesh` 增加 `node_a0107781b2f8` 覆盖（`band_5g_channel=48`、`band_5g_htmode=HE160`）并重启 zte-meshd；当前保留该覆盖。若手机重新靠近从猫仍回落到 WiFi5，再查从猫本地 11ax 关联/重连行为。
- 当前产物与保留策略：
  - 运行包：`firmware-builds/legacy-mesh-woeoff-t3r77-v2serdes-stockurx-dcf957a0/`（sysupgrade sha256 `33e3795d880eb376475c50e38877b815224360ac27775815616afa1207152198`），补丁 `g7615v2-v2-stock-urx.patch`。
  - 稳定保留包：`legacy-mesh-woeoff-dcf957a0`（`cfc09e4a...`）与 `legacy-mesh-dcf957a0`（`45b11c80...`），未覆盖；实验包 `legacy-mesh-woeoff-t3r77-dcf957a0`、`legacy-mesh-woeoff-t3r77-v2serdes-dcf957a0` 仍在本机/Release 记录中。

### 2026-12-23 仓库成果整理与 #323 固件包上架 Release

- 重新整理 `README.md` 与 `RELEASE_NOTES.md`：明确当前主猫已切换为 `legacy-mesh-woeoff-t3r77-v2serdes-stockurx-dcf957a0`（纯光纤 OMCI 纳管 G1612），补充 #323 根因/寄存器真值/验证结果、5 个保留包用途与校验和、当前现网状态（从猫 `192.168.1.236`、收光 `-6.4 dBm` 提醒、UI `HE20` 显示解析问题）及暂不并入上游新 `zmesh` 的结论。
- 新建 GitHub Release `v2026.12.23-g7615v2-fttr-omci`（`G7615V2 下行光纤 OMCI 纳管与 #323 实验固件 2026-12-23`），上传 3 个 sysupgrade 包及对应 `sha256sums-*.txt`；GitHub 返回的资产 digest 与本地 SHA256 完全一致：
  - `legacy-mesh-woeoff-t3r77-dcf957a0`：`3c2ffe2523e66659f79517362bf017465158ca65740777c09975ccb02de6e3f5`
  - `legacy-mesh-woeoff-t3r77-v2serdes-dcf957a0`：`5fea46ec68614a5ca19661cdd84f55af20487e79b35b715e4ce35cde6c5b5df9`
  - `legacy-mesh-woeoff-t3r77-v2serdes-stockurx-dcf957a0`：`33e3795d880eb376475c50e38877b815224360ac27775815616afa1207152198`
  - 三个包大小均为 19,794,195 字节；旧 Release `v2026.12.23-g7615v2-legacy-mesh` 的两个网线稳定包保持不变。
- 发布流程仍通过临时分支 `release-temp` 由 GitHub Actions 上传，主分支不保存固件二进制；临时分支与 `release-assets/` 已清理，当前仓库保留 `README.md`、`RELEASE_NOTES.md`、`PROGRESS.md`、各补丁与 #323 回复/数据记录。

### 2026-12-23 GitHub 仅保留最终运行包

- 按用户要求精简 GitHub 发布内容：只保留 `v2026.12.23-g7615v2-fttr-omci` 一个 Release，资产只留最终运行包 `zwrt-g7615v2-legacy-mesh-woeoff-t3r77-v2serdes-stockurx-dcf957a0-squashfs-sysupgrade.bin`（SHA256 `33e3795d...`，19,794,195 字节）和对应 `sha256sums-...stockurx....txt`。
- 已撤下旧 Release `v2026.12.23-g7615v2-legacy-mesh`（含 tag）以及 `t3r77`、`v2serdes` 中间包资产；GitHub 返回的资产 digest 与本地一致。虚拟机/本机上的其他固件文件未删除。
- `README.md`、`RELEASE_NOTES.md` 同步改为只描述这一个最终固件包，不再列出其他版本；提交 `61a61e4`。临时发布分支与 `release-assets/` 已清理。

### 2026-12-23 WOE 开关与 RX BA 128/256 现网对比，最终包改为 WOE on + 256

- 用户反馈最终 WOE off 包手机连主猫协商 2400M 但下载最高约 500M；连从猫可到宽带极限约 1200M。临时将 `/etc/modules.d/mt7915e` 改为 `mt7915e zte_woe_en=1 zte_woe_rx_ba128=1`，重载 `mt7915e` 后确认 `zte_woe_en=Y`、`zte_woe_rx_ba128=Y`，`/sys/kernel/debug/zte_woe` 为 `woe0 init=1 en=1 db=hw`；5G 保持 `ch36 / 160MHz`，手机 station 为 `HE-NSS 2 / 160MHz`（WiFi6 正常），测速约 1000M。
- 再切换为 `mt7915e zte_woe_en=1 zte_woe_rx_ba128=0`，确认 `zte_woe_en=Y`、`zte_woe_rx_ba128=N`，WOE 仍 `init=1 en=1 db=hw`；手机重连后测速约 1200M，达到宽带极限。
- 结论：之前的 500M 瓶颈是 WOE off；WOE on 下 256 优于 128（约 1200M vs 1000M），且未复现 WiFi6 协商异常。最终固件改为默认 `zte_woe_en=1`、`zte_woe_rx_ba128=0`（WOE on + RX BA 256）。
- dev2 修改 `files/etc/modules.d/mt7915e` 为 `mt7915e zte_woe_en=1 zte_woe_rx_ba128=0`，`make -j4 world` 完成退出码 0；产物：`squashfs-sysupgrade.bin` 19,794,195 字节，SHA256 `03edcbe628afbfe212fddd936eae53b68f070e1bce60be1b368228ab0d6babad`；initramfs SHA256 `e58b36699f85b98995c7bc25df37a11f20c886d30df87e421d81c8af2c5f8ce8`。本机目录 `firmware-builds/legacy-mesh-woeon-t3r77-v2serdes-stockurx-dcf957a0/`；dev2 `/root/zwrt-build/output-legacy-mesh-woeon-t3r77-v2serdes-stockurx-dcf957a0/`。
- 主猫当前运行时已使用相同配置（WOE on + RX BA 256），测速 1200M；仓库 Release 与 README/RELEASE_NOTES 改为只保留并描述该 WOE on 最终包。

### 2026-12-23 晚 刷入 WOE on + RX BA 256 最终包并复核

- 刷机前备份配置到 `/tmp/backup-before-woeon.tar.gz`，本机保存为 `backups/backup-before-woeon.tar.gz`；上传 sysupgrade 后校验 SHA256 与本地一致（`03edcbe6...`），`sysupgrade -T` 通过，执行 `sysupgrade -v` 时因重启断开 SSH，重启后主猫重新上线。
- 刷入后确认：`uptime` 归零后重新增长；`/etc/modules.d/mt7915e` 为 `mt7915e zte_woe_en=1 zte_woe_rx_ba128=0`，参数 `zte_woe_en=Y`、`zte_woe_rx_ba128=N`，`/sys/kernel/debug/zte_woe` 为 `woe0 init=1 en=1 db=hw`；5G `phy1-ap0`、`xiaodu-5G`、`ch36 / 160MHz`；FTTR `OMCI_SYNCED`、`online=true`、`online_count=1`，配置保留。
- 刷机后手机一度只协商到 `HE-MCS 11 / 160MHz / HE-NSS 1`（`tx 1200.9Mbps`、`rx 648.5Mbps`），单流 160MHz 上限即 1201M，所以测速上不了 1000 属正常；WOE 与 160MHz 均正常。关闭手机热点并重连后恢复 `HE-NSS 2 / 160MHz`（`rx 816.6Mbps HE-MCS 4 HE-NSS 2`，AP 侧 `tx bitrate` 字段仍受 WOE 伪造 TX status 影响显示 MCS0），确认不是固件问题。
- 当日收尾状态：最终包已刷入并稳定运行，Release 只保留 WOE on + RX BA 256 最终包及校验文件，临时发布分支已清理；后续如需继续测速，优先确认手机 station 为 `HE-NSS 2`（2SS，协商约 2400M）再测。

## 2026-12-24 组网页面从猫显示修复与仓库同步

- 修复旧 `zte-meshd` + `luci-app-zte-mesh` 组网页面 G1612 显示不准，补丁 `g7615v2-mesh-ui-fix.patch`（`package/zte/zte-meshd/files/backends/fttr-omci.uc`、`package/zte/zte-meshd/files/zte-meshd.uc`）：
  - **重复节点/在线数错误**：新增中兴 16 位 hex GPON SN 到 MAC 的转换匹配（`413031307781B2F8` -> `a0:10:77:81:b2:f8`），1905 节点与 FTTR OMCI 节点合并为同一个 G1612，不再出现 `L2-OMCI` 占位节点；`online_nodes` 从 3 修正为 2，客户端归属恢复为主猫 4 + 从猫 6。
  - **从猫管理 IP**：`resolved_ip` 优先使用 DHCP/ARP 解析到的 `192.168.1.236`，不再显示 1905 上报的 `192.168.1.2`。
  - **5G 频宽显示**：旧 ZTE OEM 1905 只带 20MHz operating class 时，显示改用节点覆盖的 `band_5g_htmode`，从猫 5G 显示 `HE160`（不再显示 `HE20`）。
  - **伪 LAN1 上联**：合并节点时用 FTTR PON + UNI1/UNI2 端口替换 OEM 1905 的内部 `eth0` 上联占位，两个 LAN 口当前均显示未插线。
  - **误报收光偏强**：FTTR 短链路健康阈值改为过载 `> -2 dBm`、偏强 `> -4 dBm`、弱光预警 `< -25 dBm`；从猫收光 `-6.5 dBm` 显示 `光路健康`，不再弹“光功率偏强”。
- 修改已直接应用到主猫 overlay 并重启 `zte-meshd`，实测 `ubus call luci.zte_mesh get_dashboard`：`online_nodes=2`、主路由 + G1612 两个节点、G1612 `ip=192.168.1.236`、`online=true`、`fttr_merged=true`、5G `HE160`、`optical_health=ok/光路健康 (-6.5dBm)`；`zte.meshd` 与 `zte-mesh-transport` 均正常运行。修改重启后保留；若后续 `sysupgrade -n` 刷 Release 二进制，需要重新编译一版并合入该补丁。
- 本机清理：`zte-onu/firmware-builds/` 仅保留 `legacy-mesh-woeon-t3r77-v2serdes-stockurx-dcf957a0`（最终包）与 `legacy-mesh-woeoff-t3r77-v2serdes-stockurx-dcf957a0`（回退包），删除其余 4 个历史测试包目录；原厂备份（`G7615v2-main/03-备份/原厂备份_20261221/`）与 `zte-onu/backups/` 配置备份未动。
- 上游新 `zmesh` 现状备注：旧 `zte-meshd` 路径已在上游主线移除，本次补丁不建议原样提交；上游新 `luci.zmesh` 已包含 FTTR 节点兜底合并、过滤伪 uplink 和仅判 weak 光路，但旧 ZTE OEM 上报 20MHz 时的 5G 频宽显示与部分非中兴/有线回传问题（open #497、#525、#437，PR #523/#524）仍在。

## 2026-12-24 主猫 zte-fttrd 静态 DBA BWmap 卡死定位与恢复补丁（PR #535）

- 现象：主猫在 FTTR 排查过程中出现 `zte-fttrd` 日志反复 `zte-fttrd: BWmap commit failed (-16)`；ONU 30 秒无响应后 `offline`，`onu_mask` 保持 0，重启从猫也不会重新发现，执行 `/etc/init.d/zte-fttrd restart` 后立即恢复在线。
- 根因：`zx201_dba_commit_bwmap()` 默认 `rc=-EBUSY`，三处硬件等待（CPU BWmap 占用、`swovr` 清零、active map 不在 counted run）失败都跳到同一个 `release:`，且不记录失败阶段；调用方 `zx201_dba_rebuild_steady_map()` / `zx201_dba_static_map()` 忽略返回值。`ctx->dba_active` 只在成功时置 true，失败不清理，也没有连续失败计数和运行期 DBA 重初始化，导致一次握手失败后静态 DBA 永久卡住，无法再发送 discovery quiet window。
- 修复（只处理 `ctx->dba_hw == false` 静态 DBA 路径）：
  - 增加失败阶段标记 `cpu_claim` / `swovr_clear` / `cbas_read` / `active_cycle` / `write_bwmap`，日志改为 `BWmap commit failed (%d) stage=%s streak=%u`；`CBAS` 读失败返回 `-EIO`。
  - commit 失败时清除 `ctx->dba_active` 并递增 `ctx->dba_fail_streak`（上限 255）。
  - 连续 3 次失败后调用 `zx201_dba_init_maps(ctx, ctx->chip_id, NULL)`，成功后恢复 `DBA_PLOAM_CTRL=0x00000011`、`DBA_TMCTRL=0x00020000`；恢复逻辑 30 秒最多一次，`ctx->dba_hw` 为真时跳过。
  - `zx201_olt_hw_init()` 重置 `dba_active`、`dba_fail_streak`、`dba_recover_mono`；一次成功 commit 清零 `dba_fail_streak`。
- 验证与限制：
  - 基于 dev2 `/root/zwrt-build/ZWRT` 的 `dcf957a0` 基线应用补丁，`make package/zte/zte-fttrd/compile` 编译成功（BUILD_RC=0）；验证后已还原 dev2 源码备份，未改变当前运行包。
  - 针对上游最新 `next`（`693c4db2`，含 #499/#500/#501/#502）整理上游版补丁，`patch -p1 --dry-run` 可干净应用；尚未在最新 `next` 真机上做完整编译与运行时验证。
  - `ctx->dba_hw` 硬件 DBA（#502）路径保持原样：`zx201_dba_commit_bwmap()` 仍在开头对 `dba_hw` 提前返回 `-EBUSY`，不进入新的恢复逻辑。
  - 另一个独立问题：主猫软重启后 FTTR 不恢复、需断电一分钟再上电，涉及硬件复位/电源时序，未包含在本 PR 中。
- 上游提交：
  - 已创建 fork `notCoder001/ZWRT`，分支 `fix/fttrd-bwmap-recovery`，提交 PR [`fxfall/ZWRT#535`](https://github.com/fxfall/ZWRT/pull/535)，标题 `zte-fttrd: recover from static DBA BWmap commit stalls`，base `fxfall/ZWRT:next`。
  - 最终 PR 差异：2 files changed，`+53 -3`（`package/zte/zte-fttrd/src/zte_fttrd.h` +2，`package/zte/zte-fttrd/src/zx201_olt.c` +51/-3）；上传过程中 Windows CRLF 导致的全文件 diff 已规范化为 LF 并复核。
  - 补丁存档：`g7615v2-fttrd-bwmap-recovery.patch`（基线 `dcf957a0` 版）、`g7615v2-fttrd-bwmap-recovery-upstream-next.patch`（上游 `next` 版）。
- 当前运行包 `legacy-mesh-woeon-t3r77-v2serdes-stockurx-dcf957a0` 未重新编译包含本补丁；本次只提交上游 PR 与整理仓库记录。

### 2026-12-24 #414 灯位最新进展与后续计划

- 上游 `#414` 中 `154038273` 反馈其电信版 G7615V2（`vid=77`）已修复 3 颗灯：`led_power` 改为 `gpio1.6`、`led-wlan` 改为 `gpio1.13`、`led-wps` 改为 `gpio0.6`；并自建仓库 `154038273/zwrt-g7615v2-led-fix` 自动跟随上游 `next`，仅注入这三处 DTS 灯位修改。
- 对照我们的当前固件：电源 `gpio1.6`、无线 `gpio1.13` 已与其一致；差异仅在 WPS：我们这批判测 `gpio0.5` 有效，对方那批为 `gpio0.6`（同为 `vid=77` 的两批硬件），因此当前 DTS 保持 `gpio0.5`，不盲目改成 `gpio0.6`。
- 对方同样未定位 `光纤接入` 和 `光下联` 两颗灯；其仓库未包含我们已有 FTTR、UI、WOE 等修改，暂不并入。
- 计划：先记录 WPS 双批次运行时兼容方案（DTS 同时声明 `gpio0.5` / `gpio0.6` 两路 LED，`zte-meshd.uc` 对 `green:wps` 与 `green:wps-alt` 同步驱动；可选 UCI `wps_led=auto|gpio05|gpio06`），暂不单独重编；等上游对 `光纤接入` / `光下联` 等其他灯光有进展后一起修复、重编并验证。

## 2026-12-24 从猫软重启后 OMCI timeout 循环（待统一修复）

- 操作：清掉主猫 `zte_mesh.node_a0107781b2f8.band_5g_htmode='HE160'` 覆盖后重启 `zte-meshd`，并向从猫发送 `i1905_action cmd=zte_reboot`。
- 现象：从猫重启后主猫 `zte-fttrd` 日志反复 `O4->O5 ONLINE ... OMCI timeout in phase 1 step 0` → `OMCI provisioning retry, attempt 2` → `silent for 30s, offline` → `O3->O4->O5` 循环；`ping 192.168.1.236` 100% 丢包，必须人工介入才恢复。
- 恢复：执行 `/etc/init.d/zte-fttrd restart` 后立即 `provisioned over OMCI (uni=2 veip=1 tcont=0x8001)`，从猫恢复在线（ping 约 1ms），无需给从猫断电。
- 与 PR #535 的区别：`#535` 针对 `BWmap commit failed (-16)`，恢复点是 DBA/BWmap 重初始化；本次是 O5 后 OMCI provisioning timeout，恢复点是 ONU/OMCI 会话状态。当前主猫 `/usr/sbin/zte-fttrd` 仍是旧版，未包含 `BWmap stalled / recovery` 逻辑；两者不能互相替代。
- 与此前“软重启连不上、断电一分钟再上电”的关系：属于同一类问题；现在证明主猫 `zte-fttrd restart` 也能打破 OMCI 循环，倾向于主猫侧 ONU/OMCI 会话在从猫软重启后没有干净重建，而不一定是从猫必须断电。
- 后续统一修复方向：在 `zte-fttrd` 中检测 ONU 已 `O5 ONLINE` 但 OMCI 连续超时/反复 offline 重发现时，自动清理/重置该 ONU 的 OMCI 会话并重新 provision，不重启整个 daemon、不要求从猫断电；暂不纳入 PR #535，等待与软重启恢复问题统一处理。
- 附带问题：清掉从猫节点 5G 覆盖并重启从猫后，从猫上报 `wifi_gen=5`，手机连接从猫协商 1733M（VHT160，Wi-Fi 5），主猫 `wifi5_compat='0'`；`peers_1905` 的 `bw_mhz=20` 与实际协商速率不符。按 2026-12-23 记录，需用普通账号 `useradmin` 登录从猫 `8080` 隐藏页 `getpage.gch?pid=1002&nextpage=net_11n_conf_t2.gch`，重新提交 `BandWidth=160MHz`、`Channel=48`、`AutoChannelEnabled=0` 等（注意 `IF_ACTION=apply`、`IF_CONFIGTAG=Y`），待后续统一验证。

## 2026-12-24 最终整合包：zte-fttrd 对齐上游 + 旧 mesh 保留

- 最终包：`legacy-mesh-fttrd-upstream-dcf957a0`
  - 固件：`zwrt-zte-zx279133-zte_g7615v2-squashfs-sysupgrade.bin`（19,814,675 字节）
  - SHA256：`7ff38e4cced473e32d841b171972d89115a97d8fb1c275def3bbbaddcffd8916`
  - 基于 `dcf957a0`，继续保留从 `f3f64be` 恢复的旧 `zte-meshd` + `luci-app-zte-mesh`，并编入 `g7615v2-mesh-ui-fix.patch`。
  - `package/zte/zte-fttrd` 整包替换为上游 `next`（`9af2f68b`）版本，`PKG_RELEASE=30`，与上游 diff 为空；包含 #455/#459/#496/#499/#500/#501/#502/#535。
  - 运行状态：`urx_profile=native`、`dba_mode=static`；`zte-fttrd` 启动日志 `upstream RX 1.244G native (serdes=0x62002200)`。
  - 主猫刷入后从猫重新完成 `provisioned over OMCI (uni=2 veip=1 tcont=0x8001)`，状态 `OMCI_SYNCED`，地址变为 `192.168.1.2`，ping 约 1ms，Mesh 节点 `online=true`。
- #459 本地放宽已撤回：试过单从猫 + native 接收放宽触发条件，日志确实出现 `registering it again (1/5~3/5)`，但重新 ranging 后 EqD 仍为 `265185`、OMCI 仍超时，证明该场景是上游突发的 EqD/应答丢失之外的从猫 OMCI 栈卡死；现已恢复上游条件 `ctx->urx_2x && zte.mesh_other_onu_in_service()`，与上游保持一致。
- 上游 Mesh 页面现状：旧 `zte-meshd` / `luci-app-zte-mesh` 仍被移除；G7615V2 默认仅编入 `luci-app-zte-fttr`（“FTTR 全光组网”：概览与光纤拓扑 / 从光猫准入与业务 / 光路遥测与诊断）。`luci-app-zmesh` 仅在手动加入包时提供新 ZMesh 页面，G7615V2 默认包列表仍只有 `prplmesh` + `prplmesh-helper`。
- 当前遗留：从猫重启后的 OMCI timeout 仍未有主猫侧自动恢复（上游 #459 不覆盖单从猫）；从猫 5G 的 8080 配置确认 `BandWidth=160MHz / Channel=48 / Standard=ax / 11axMode=1`，终端偶发上报 `wifi_gen=5` 时需重连；LED 剩余灯位待上游。
