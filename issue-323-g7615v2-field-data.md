# 回复草稿：G7615V2 实测数据（供贴到 fxfall/ZWRT issue #323）

> 复制下面分割线以内的内容直接回复到 
>
> [https://github.com/fxfall/ZWRT/issues/323](https://github.com/fxfall/ZWRT/issues/323)



***

## G7615V2（非 A 批次）+ 原厂 G1612 实测数据补充

感谢维护者的详细指引，按 E1–E5 的思路在真机上测了一轮，反馈结果供参考。

### 环境



* 主光猫：ZXHN **G7615V2（非 A 批次，**`chip_id=0xffffffff`**）**，固件 ZWRT / ImmortalWrt 25.12-SNAPSHOT `r0-c0cdf5d`（`all-20261220-1826-c0cdf5d6`，Linux 7.3.9）

* 从光猫：**G1612 原厂固件**，SN `413031307781B2F8`（MAC `a0:10:77:81:b2:f8`），接下行蓝口光纤，无分光器、无衰减器（直连）

* 内核模块：把 PR #275 的 15 字 V2 SerDes 表写入 `/lib/modules/7.3.9/zx279201.ko` 的 `.rodata`（sha256 `ac873501...`），因为 `/etc/modules-boot.d/29-zte-zx279201` 先于 overlay 加载，改文件后不生效，改用 `unbind → rmmod → insmod → miniolt_power 0/1` 热加载后生效。

* 生效确认：启动日志 `upstream RX 1.244G native (serdes=0x62002200)`，`0x06004c` 等寄存器回读与 V2 表一致。

* `zte-fttrd` 为 `r0-c0cdf5d` 自带二进制（53500 B）。

### 基线现象



* 发现 → 测距 → O5 **可以成功**（`EqD=265175~265183 bits`，约 9.7–10.1 m，中间偶发 `ranging timeout` 需要重来几次）。

* O5 后约 13 s 报 `OMCI timeout in phase 1 step 0`（MIB Reset 无应答），重试后 `silent for 30s, offline`，然后循环。

* 上行 PLOAMu CRC 通过率约 2%–10%：


  * `ploam_crc_ok=42 ploam_crc_err=700 burst_sop=743 burst_eop=743 upstream_ploam=743`

  * `ploam_crc_ok=47 ploam_crc_err=1257 burst_sop=1306 ...`

  * `burst_sop == burst_eop == upstream_ploam`，即突发框架能检出，但 PLOAMu 几乎全 CRC 错。

* **O5 稳态期间主猫收不到任何上行突发**：进 O5 后连续 1 s×8 及 14 s 采样，`burst_sop` 原地不动（如 466→466），`0x0302a1(alloc) == 0x0302a2(ploam) == 466`（AV5 正常时是 `alloc ≈ 2×ploam−27`）。

* `0x030270`（URX\_BIP\_ERR）累计在涨（观察到 703）。

* native hw\_init 后寄存器回读：


  * `0x030220 = 0x2`、`0x030221 = 0xee`（写 `0x10ee`，bit12 不保留）

  * `0x030223 = 0x2fab5983`

  * `0x030224 = 0x0029ffff`（**写&#x20;**`0x2f29ffff`**&#x20;只回来&#x20;**`0x0029ffff`**，最高字节没写进去**）

  * `0x030225 = 0x90228300`

### 在线寄存器实验（原版 daemon，每次改完 `laser_off` 3 s → `laser_on`）



| 试验   | 写入                                                | 现象                                                                               |
| ---- | ------------------------------------------------- | -------------------------------------------------------------------------------- |
| E4.1 | `0x030224 = 0x00291f0f`（读回一致）                     | 1612 能到 O5，但 O5 后 14 s 内 `burst_sop` 466→466 零增长，仍 `OMCI timeout phase 1 step 0` |
| E4.2 | `0x030224 = 0x00041f1b` + `0x030225 = 0x902c8300` | 更差：`O3->O4 discovered` 后 `ranging timeout`，Reach 不了 O5                           |
| E4.3 | `0x030225 = 0xa62c9937`（wincfg 保持 `0x0029ffff`）   | 完全收不到上行：70 s 内 `burst_sop` 停在 1306 一点都不涨，无 discovered                            |

每次实验后重启 `zte-fttrd` 均可恢复默认寄存器，主猫主宽带不受影响。E3（5–10 dB 衰减）手上没有衰减器 / 分光器，未测。

### 额外试验：让 native 模式也跑 `tune`（二进制补丁）

怀疑 `zx201_tune_onu()` 在 native 下被 `if (!ctx->urx_2x) return true;` 跳过，试着放开门控看 tune 能否找到好参数：



* 反汇编定位 `zx201_tune_onu` @ `0x4059f4`，`0x405a10: ldrb w1,[x0,#0x31]`（`ctx->urx_2x`，偏移 0x31 已由 `zx201_urx_apply_rate` 的 `ubfx #0x19,#1; eor; strb [x19,#0x31]` 确认），`0x405a14: tbnz w1,#0,#0x405a34`。

* 把 `0x405a14`（文件偏移 `0x5a14`）改为 `b 0x405a34`（`0x14000008`），使 native 模式也执行 tune。

* 实测日志确实跑了 tune：



```
receiver tuned, errors 28816 -> 7688 (preamble 56, EqD +1)
no clean receiver setting, restarting laser (1/3, next backoff 30s)
```



* 但看数值：`errors` 是 “期望突发数 × 权重” 减去收到的 SOP 数。450 ms 基准 ≈ 3600 帧 ×8=28800，候选项 120 ms ≈ 960 帧 ×8=7680，**说明 before 和 8 组候选 {T3,EqD} 在稳态一个突发都没收到（got=0）**，差异只是采样时长不同。tune 救不了，已恢复原版 daemon。

### 疑问 / 供维护者参考



1. `0x030224` 写 `0x2f29ffff` 只保留 `0x0029ffff` 是不是正常的（高位自清 / 只读）？

2. V2 上安静窗（O3/O4 ranging）能收到 SN/Ranging 的 PLOAMu（所以偶尔能到 O5），但稳态 BWmap 下 `burst_sop` 完全不涨、`alloc == ploam`—— 这更像 1612 没在稳态 grant 上发（ONU 侧没真正进 O5？），还是 V2 native 下稳态接收窗口 / 定界没打开？V2 上有什么办法区分吗？

3. r0-c0cdf5d 之后有新的 V2 相关提交 / 参数可以实测的话，我可以继续跑并回传数据。



***

## 附：本地留档的原始观测（不给上游）



* 2026-12-21 19:35:48 `O4->O5 ONLINE ... EqD=265179 bits (~9.7m) omci_gem=0 data_gem=0x100`；19:36:01 `OMCI timeout in phase 1 step 0`；19:36:04 `retry attempt 2`；19:36:17 timeout；19:36:21 `silent for 30s, offline`

* 多次 `ranging timeout`：19:37:08、19:39:08、19:44:07、19:45:06、19:51:26

* 补丁版 daemon sha256 `2a1a0f...`（本机 `zte-onu/fttr-v2-patch/zte-fttrd.tune-native.bin`）；原版 daemon sha256 `b7cf97785b203c5bb6eb75b3107002f43e2ddad3710895a812d5bc1182c95c44`（主猫 `/root/zte-fttrd.orig.bak`，已恢复使用）

* 恢复后主猫状态：`laser_on=true`、`online_count=0`、WAN 正常（ping 223.5.5.5 / HTTPS 均通）