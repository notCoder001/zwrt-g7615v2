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
