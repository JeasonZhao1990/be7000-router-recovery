# R6 联合试停与 R3 原生化 Review（2026-12-09）

## 结论

- R6 联合试停：**不通过**。R6 Core 与 R6 Rules 在 12 月 6 日路由器启动后均恢复运行，且重启策略仍为 `always`；因此无法证明试停期间持续停止。
- R3 原生化：**有条件通过**。原生进程、TUN、策略路由、DNS 和转发规则当前有效，但仍存在重复 Mihomo 实例、外置 Docker/USB 依赖，以及开机后规则曾丢失的实际证据。
- R17：旧 Docker 容器停止；原生 R17 健康检查返回成功，规则表存在。

## 现场证据

- 当前运行：`/data/be7000-r3-native/mihomo/mihomo-native-20261203`；统一健康检查通过。
- 旧 R3 Docker 已停止（`restart=no`）；R17 Docker 已停止（`restart=no`，历史退出码 70，重启次数 9）。
- R6 Core、R6 Rules 当前运行，均为 `restart=always`，最近一次启动为 2026-12-06。
- 另有 `/usr/local/bin/mihomo -d /run/mihomo` 进程运行；用途需进一步映射，故不能宣称原生 R3 是唯一 Mihomo 接管者。
- `br-lan -> b7g-tun-r3`、TUN 返回 LAN 的 FORWARD 规则、IPv4 表 2074 与 IPv6 表 2022 当前存在。
- 2026-12-07 路由器重启后曾实际出现 TUN 存在但策略规则和 Wi-Fi 转发规则丢失，导致无线客户端“已连接但不可上网”；随后补回规则并加入 `/etc/init.d/b7g-r3-native`。

## 资源（当前 vs 基线）

| 指标 | 基线 | 当前 | 变化/边界 |
|---|---:|---:|---|
| MemTotal | 804516 KiB | 804516 KiB | 不变 |
| MemAvailable | 238000 KiB | 124968 KiB | -113032 KiB；负载不同，不能归因于单一迁移 |
| SwapTotal | 262140 KiB | 262140 KiB | 不变 |
| SwapFree | 236028 KiB | 239720 KiB | +3692 KiB |
| SUnreclaim | 279900 KiB | 256860 KiB | -23040 KiB |
| Docker Mihomo RSS | 85368 KiB | 8272 KiB（当前 `/usr/local` 进程） | 进程归属/负载不等价，不能直接认定释放收益 |
| 原生 Mihomo RSS | — | 173476 KiB | 当前实测 |
| dockerd RSS | 30216 KiB | 22688 KiB | 当前实测 |
| containerd RSS | 20772 KiB | 11516 KiB | 当前实测 |
| /data 可用 | 11328 KiB | 2612 KiB | 下降 8716 KiB，余量很紧 |

`/data` 当前 87% 使用；Docker 数据、Swap 和规则运行文件仍在 USB/外置存储依赖范围内。

## R6 退役准备清单（本轮未执行）

1. 先将两个 R6 容器的重启策略改为 `no` 并在维护窗口停止，保留容器和镜像。
2. 记录容器 ID、挂载、镜像和 `/data/be7000-r6-memory` 等目录清单。
3. 将确认无运行依赖的历史文件做可恢复归档；本轮不移动、不删除。
4. 观察至少一个完整业务窗口，再评估删除；恢复路径为原容器/归档原位恢复。

## 风险与后续

- R6 当前自动恢复，正式退役验收未通过；不得删除 R6 资源。
- 原生 R3 仍依赖 USB 上 Docker 引擎/外置 Swap 环境，并保留 USB 规则与回滚文件；完全脱离 USB 尚未完成。
- procd 脚本已安装并启用，但需解决与现有 firewall/network reload 的并发和重复 Mihomo 实例问题后，才能宣称开机恢复可靠。
- 先停用 R6 的自动恢复并重新观察，再处理重复 Mihomo 归属和 /data 容量；不在本记录中执行生产变更。

## 2026-12-09 处理进展

- 已确认 `/usr/local/bin/mihomo` 属于 R6 Core 容器，而非第二个 R3 实例。
- 已将 R6 Core 与 R6 Rules 的重启策略改为 `no` 并停止；容器、镜像和 USB 数据保留。
- R3 原生 Mihomo 与 R17 健康检查保持通过；未重启路由器、未重载防火墙、未退出 Docker/Swap。
- R6 联合试停观察期从本次停止时刻重新开始；尚无资格宣称通过。
