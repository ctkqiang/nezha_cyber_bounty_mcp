---
name: wireless-rf
title: 无线 / RF（非 Wi-Fi 无线电）
description: 用于目标具有非 Wi-Fi 无线电攻击面时——蓝牙/BLE（GATT、配对、KNOB/BIAS/BleedingTooth）、Zigbee/Thread/Matter 与 Z-Wave mesh（Touchlink、S0 降级）、LoRaWAN/Sub-GHz LPWAN、SDR 捕获/重放/rolljam、智能锁/医疗/IoT 无线电。Wi-Fi/WPA/evil-twin 请见 network-attack。
platforms: [all]
severity_hint: 按实际影响评估
tags: [offensive-claude, wireless-rf]
source: https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/wireless-rf/SKILL.md
license: MIT
author: hypnguyen1209
---

# 无线 / RF（非 Wi-Fi 无线电）

**Wi-Fi 之外**的无线电攻击面：蓝牙（BLE + Classic）、802.15.4 mesh（Zigbee/Thread/Matter）、
Z-Wave，以及 LPWAN/Sub-GHz（LoRaWAN、ISM 滚动码 / OOK-ASK）。针对 Wi-Fi、WPA2/WPA3、evil-twin 与
802.1X，请使用 `network-attack`（`references/wireless-attacks.md`，该文件现在也涵盖 KRACK/FragAttacks
与 WPS）。部分改编自 Claude-Red（MIT，Kai Aizen/SnailSploit）——见 `THIRD-PARTY-NOTICES.md`。

## 使用场景

- 审计 **BLE** 设备（智能锁、可穿戴设备、医疗设备、追踪器）：GATT 枚举、未认证特征读写、配对
  模式识别、LTK 恢复、嗅探、配套应用逆向。
- **Bluetooth Classic** 目标：加密密钥熵降级（KNOB）、冒充（BIAS）、BlueZ/协议栈
  内存破坏（BlueBorne / BleedingTooth）。
- **Zigbee / Thread / Matter / Z-Wave** 家庭/楼宇自动化：Touchlink 调试滥用、明文
  密钥传输、S0 密钥交换降级、mesh 命令的重放/AiTM。
- **LoRaWAN / Sub-GHz**：join-accept / 上行重放、ABP 计数器与 nonce 重用，以及针对 OOK-ASK
  遥控器（车库门、大门、部分汽车钥匙）的通用 ISM 捕获→重放 / rolljam。
- 你拥有（或可以申请）合适的无线电硬件：双模 BT 适配器 + BLE 嗅探器（Sniffle/Ubertooth）、
  KillerBee 支持的 802.15.4 网卡、RfCat 加密狗（CC1111），和/或 SDR（RTL-SDR、HackRF）。
- **如果 RF 目标或其频段不在范围内，立即停止。** RF 天然跨越边界（你会听到
  邻居的信号）。在发射前确认 `scope.json` 与物理/RF 授权。干扰、
  类 deauth 破坏，以及针对安全/医疗系统的重放可能违法且危险——
  见 OPSEC 与检测。

## 技术映射

| 技术 | ATT&CK | CWE | 参考 | 脚本 |
|-----------|--------|-----|-----------|--------|
| BLE GATT 枚举 + 未认证特征读写 | T1040 / T1592 | CWE-306 | references/bluetooth.md | scripts/rf_recon.sh |
| BLE LE-Legacy Just-Works LTK 恢复（crackle） | T1557 | CWE-322 | references/bluetooth.md | - |
| BLE 嗅探 / 主动 MITM（Sniffle/btlejack） | T1040 / T1557 | CWE-319 | references/bluetooth.md | scripts/rf_recon.sh |
| BT Classic 密钥熵降级（KNOB，CVE-2019-9506） | T1557 | CWE-326 | references/bluetooth.md | - |
| BT Classic 冒充（BIAS，CVE-2020-10135） | T1557 | CWE-287 | references/bluetooth.md | - |
| BlueZ/协议栈 RCE（BleedingTooth CVE-2020-12351/12352） | T1200 | CWE-787 | references/bluetooth.md | - |
| 蓝牙数据外带 | T1011.001 | CWE-319 | references/bluetooth.md | - |
| Zigbee Touchlink 调试滥用 / 重置 | T1557 | CWE-284 | references/mesh-iot-radio.md | scripts/rf_recon.sh |
| Zigbee/ZLL 明文密钥传输 + 重放 | T1040 / T1557 | CWE-319 | references/mesh-iot-radio.md | scripts/rf_recon.sh |
| Z-Wave S0 密钥交换降级（"Z-Shave"） | T1557 | CWE-757 | references/mesh-iot-radio.md | - |
| LoRaWAN join-accept / 上行重放 | T1602 | CWE-294 | references/lpwan-subghz.md | - |
| LoRaWAN ABP 计数器 / nonce 重用 | T1040 | CWE-323 | references/lpwan-subghz.md | - |
| Sub-GHz OOK-ASK 捕获→重放 / rolljam | T1557 | CWE-294 | references/lpwan-subghz.md | scripts/rf_recon.sh |

## 快速开始

```bash
# 0. 先授权——确认 RF 目标/频段在范围内（RF 会穿墙）。
python3 ../coding-mastery/scripts/_lib/scope_guard.py --target "<device-id-or-mac>" || exit 3

# 1. BLE 侦察：发现、枚举 GATT、标记未认证的可写特征
sudo bash scripts/rf_recon.sh ble-scan
sudo bash scripts/rf_recon.sh ble-enum <BD_ADDR>      # 服务/特征 + 读/写权限

# 2. BLE 配对/加密：识别配对方式；LE-Legacy Just Works -> crackle 可恢复 LTK
#    （用 Sniffle/Ubertooth 将配对过程抓成 pcap，然后：）
crackle -i pairing.pcap                                # 若为 LE Legacy 则恢复 LTK/STK

# 3. 802.15.4 mesh 侦察（KillerBee）：发现 Zigbee 网络 + 信道
sudo bash scripts/rf_recon.sh zb-scan                  # 在信道 11-26 上运行 zbstumbler

# 4. Sub-GHz 捕获 -> 分析 -> 重放（RfCat / SDR）。先用 rtl_433 做指纹识别。
sudo bash scripts/rf_recon.sh subghz-id                 # rtl_433 协议/型号指纹
#    然后在 Universal Radio Hacker（URH）中捕获+重放，留意滚动码。
```

## OPSEC 与检测（摘要）

| 技术 | 遥测 / IOC | 检测 | OPSEC / 法律备注 |
|-----------|-----------------|-----------|--------------------|
| BLE 扫描/枚举 | 可连接广播探测；重复的 GATT 连接 | BLE WIDS（少见）；应用侧连接异常 | 被动 `hcitool lescan`/Sniffle 很安静；枚举是正常客户端行为 |
| BLE MITM / LTK 恢复 | 克隆的广播者；第二个设备持有连接 | 重复 BD_ADDR；RSSI/双射频异常 | LE Legacy Just Works 是薄弱路径；LE Secure Connections（ECDH）可击败 crackle |
| KNOB / BIAS（Classic） | 重新协商出的低熵密钥；意外的重新配对 | 已修补的协议栈会拒绝 1 字节熵 / 要求 MITM 保护 | 需要近距离 + 时间窗口；已修补主机（2019/2020 之后）可缓解 |
| BleedingTooth / BlueBorne | 目标 BlueZ/协议栈崩溃或重启 | 崩溃遥测；内核/协议栈补丁级别 | 内存破坏 = 崩溃/DoS 风险；先在实验环境验证，取得书面签字 |
| Zigbee Touchlink / 明文密钥 | Touchlink 扫描/识别；设备离开/重新加入 | 802.15.4 IDS（少见）；协调器加入日志 | Touchlink 距离滥用可能把整栋楼的灯恢复出厂设置——严格控制范围 |
| Z-Wave S0 降级 | 在期望 S2 时发生 S0 密钥交换 | 控制器 S2 引导日志 | 需要在（重新）配对期间在场；S2 可抵御 |
| LoRaWAN 重放 | NS 处出现重复帧计数器；join 洪泛 | NS 帧计数器监控；join-nonce 检查 | 1.0.x 比 1.1 更弱；下行重放可切换执行器 |
| Sub-GHz 重放 / rolljam | 带内干扰能量 + 延迟重放 | RF 频谱监控（ISM 上少见） | **在多数司法辖区干扰是违法的**；rolljam 可击败滚动码但需要干扰+捕获——仅限明确授权 |

## 深入阅读

- **references/bluetooth.md** —— BLE（GATT 枚举与未认证读写、配对方式识别、使用 crackle 恢复 LE-Legacy
  Just-Works LTK、Sniffle/btlejack 嗅探与主动 MITM、配套应用逆向、锁/医疗/可穿戴设备的设备类别
  作战手册）与 Bluetooth Classic（KNOB CVE-2019-9506、BIAS CVE-2020-10135、
  BlueBorne、BleedingTooth CVE-2020-12351/12352/24490、BLESA、SweynTooth）。每种技术的检测 + OPSEC。
- **references/mesh-iot-radio.md** —— 802.15.4 mesh：Zigbee（Touchlink/ZLL 调试滥用与主密钥
  泄漏、明文密钥传输、NWK/APS 重放、KillerBee/zbstumbler/zbdump）、Thread/Matter（调试、
  OpenThread 实验环境），以及 Z-Wave（S0 密钥交换降级 "Z-Shave"、S2 引导、Scapy-radio/EZ-Wave、RfCat）。
- **references/lpwan-subghz.md** —— LoRaWAN（1.0.x 与 1.1 的根/会话密钥、join-accept 与上行重放、ABP
  计数器/nonce 重用、gr-lora/ChirpStack 实验环境）以及通用 Sub-GHz/ISM（rtl_433 指纹识别、RfCat CC1111、
  HackRF + Universal Radio Hacker 捕获→重放、OOK-ASK 滚动码 vs 固定码、rolljam 原理与合法性）。

## 交叉引用

- **Wi-Fi / WPA2 / WPA3 / evil-twin / 802.1X / KRACK / WPS →** `network-attack`（`references/wireless-attacks.md`）。
- **配套应用 / 固件逆向 →** `reverse-engineering`；**移动应用配对逻辑 →** `mobile-pentest`。
- **必需：** 发射前先读 `scope-discipline`；任何 `[CONFIRMED]` 之前先读 `finding-discipline`
  （广播出的特征不等于影响——你必须读写它或恢复密钥）。仅限授权（`TERMS.md`）。

---

> 来源：[offensive-claude](https://github.com/hypnguyen1209/offensive-claude/blob/main/skills/wireless-rf/SKILL.md)
> 作者：hypnguyen1209；许可证：MIT
> 本文件为中文逐句翻译；代码块、命令、Payload、URL 与专有名词保持原文，结构未做删改。
> 上游 references/scripts 未随本技能导入；需要时请查看 source 中的同目录文件。
