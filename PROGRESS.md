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

## 待办

- [ ] 等首次全量 `make -j2` 完成并确认退出码 0
- [ ] 打开 `CONFIG_PACKAGE_luci-app-prism=y`
- [ ] 修改 `led-wlan` 为默认常亮，去掉 `phy0tpt`
- [ ] 增量重编，确认镜像包含 `luci-app-prism`、`luci-app-zmesh` 和 LED 修改
- [ ] 刷入新固件并验证：网线回传纳管 G1612、无缝漫游、无线灯常亮
- [ ] 做 G7615V2 单机型精简包集，去掉 `prplmesh*` 和未用 LuCI 应用
- [ ] 继续跟踪 issue #411（160MHz/WOE）与 #323（PON/OMCI）