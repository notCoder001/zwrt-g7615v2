# dev2 构建说明

## 环境

- 主机：`dev2`，局域网 `192.168.1.18`
- 系统：openEuler 22.03 LTS-SP4，x86_64
- 资源：2 vCPU / 7.2 GiB RAM / 5 GiB swap；根分区约 44G
- 源码目录：`/root/zwrt-build/ZWRT`
- 上游仓库：`fxfall/ZWRT`
- 上游分支：`next`
- 基线提交：`dcf957a0c4ac58f89c193d1875f49a79512166b2`（2026-12-22 00:01:30 +0800，`zmesh: prevent 5G open WSC password leak and support split-band in TPDS (#386)`）

## 已执行步骤

```sh
cd /root/zwrt-build/ZWRT

# feeds
./scripts/feeds update -a
./scripts/feeds install -a

# 生成配置（.config 核心项）
cat >> .config <<'EOF'
CONFIG_TARGET_zte=y
CONFIG_TARGET_zte_zx279133=y
CONFIG_TARGET_zte_zx279133_DEVICE_zte_g7615v2=y
CONFIG_PACKAGE_luci-app-zmesh=y
EOF
make defconfig

# 下载源码包
make download -j2
```

源码修改：

- `target/linux/zte/files/arch/arm64/boot/dts/zte/zx279133-zte-g7615v2.dts`
  - `led_power`：`gpio1.13` → `gpio1.6`
  - `led-wlan`：`gpio1.6` → `gpio1.13`
- `target/linux/zte/image/boards/community/zte_g7615v2.mk`
  - `DEVICE_PACKAGES` 追加 `luci-app-zmesh`

## 首次构建

root 执行 `make` 时 `tools/tar` 的 configure 会因 root 检查失败，需要：

```sh
export FORCE_UNSAFE_CONFIGURE=1
cd /root/zwrt-build/ZWRT
make -j2 > /tmp/build.log 2>&1
echo $? > /tmp/build.rc
```

实际通过 `screen -dmS zwrt` 后台运行，日志在 `/tmp/build.log`，完成标记 `/tmp/build.rc`（存在即结束，0 成功）。

## 后续增量构建

首轮完成后准备：

```sh
cd /root/zwrt-build/ZWRT
# 在 .config 中加入：
# CONFIG_PACKAGE_luci-app-prism=y
# 修改 DTS：led-wlan 去掉 phy0tpt 触发，改为默认常亮
export FORCE_UNSAFE_CONFIGURE=1
make -j2 world
```

## 预期输出

- 目标目录：`bin/targets/zte/zx279133/`
- 需确认：
  - 镜像包含 `luci-app-zmesh`
  - 镜像包含 `luci-app-prism`
  - 物理无线灯常亮（无流量闪烁）