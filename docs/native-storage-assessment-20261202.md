# 2026-12-02 R3/R17 原生化存储可行性调查

## 现场只读证据

通过 MCP1 SSH 读取文件系统容量、MTD 分区、Docker 容器大小、挂载来源、现行 Mihomo 可执行文件长度及 R17 控制脚本长度。未迁移任何文件，未修改配置、重启服务或干预 R6 联合试停。

| 项目 | 实测 |
| --- | ---: |
| 系统根文件系统 | 32768 KiB，总可用 0 KiB |
| 内部 /data | 总 21100 KiB，已用 8648 KiB，可用 11340 KiB（11.07 MiB） |
| USB 文件系统 | 总 961218576 KiB，已用 858491888 KiB，可用 53872316 KiB（51.38 GiB），报告使用率 94% |
| R3 当前 Mihomo 程序 | 46596222 字节（44.44 MiB） |
| R3 挂载目录（含历史文件） | 1056 KiB |
| R3 现有内部独立恢复目录 | 64 KiB |
| R17 控制脚本 | 2232 字节 |
| R3 容器虚拟镜像尺寸 | 67.8 MB |
| R17 容器虚拟镜像尺寸 | 23.6 MB |
| simple-docker | 可写层 114 MB，虚拟总尺寸 181 MB |
| MemTotal / MemAvailable | 804516 / 260728 KiB |
| SwapTotal / SwapFree | 262140 / 233468 KiB |
| CPU 架构 | aarch64 |

Docker 虚拟镜像尺寸不等于原生部署所需容量，共享镜像层也不能重复计入可回收容量。

## 判断与拟议方案（未实施）

- 当前 Mihomo 程序本体大于内部可用空间约四倍，不能直接完整迁入内部闪存。即便停止或删除 USB 上的旧容器，也不会增加内部闪存容量。
- R17 控制脚本本身体积很小，适合评估原生运行；尚未核实全部宿主机依赖、启动持久化和防火墙恢复顺序，不能认定已迁移可用。
- 可优先采用混合存储的原生部署：内部保存必要的配置、启动与恢复逻辑，USB 保存 Mihomo 程序及较大数据、日志与备份。R17 防护应独立于 Mihomo 及 USB 故障生效。这样可研究脱离 Docker，但尚不能彻底消除对 USB 的依赖。
- /tmp 为易失性 RAM 文件系统，不作为持久化安装位置；当前可用内存约 255 MiB，不建议仅为迁移而将整个程序常驻 tmpfs。
- 不修改固件分区、不强行压缩或重分区；固件分区空间不能当普通可写空间。没有实际测试压缩体积、可执行依赖或原生启动，不对最终无 USB 部署作保证。
- 当前保持 R6 联合试停；仅归档调查，不执行 R3/R17 迁移或 simple-docker 退役。


## 追加：SimpleDocker 实际存储专项调查

通过 MCP1 只读查询容器进程可执行文件、OverlayFS、数据卷、日志及内部文件分布。主程序 /app/SimpleDocker/App 为 20049838 字节，Redis 为 11185936 字节，BusyBox 为 894576 字节；容器根文件系统及数据卷位于 USB。dockerd 与 containerd 的实际可执行文件也位于 USB 上的 Docker binaries 目录。

| 专属占用 | KiB |
| --- | ---: |
| 容器可写层 | 111540 |
| 数据卷 | 36 |
| 当前日志 | 15780 |
| 合计 | 127356（124.37 MiB） |

镜像共享层、元数据及轮转日志未单独量化，实际回收量取决于删除范围。内部 /data 可用空间仍为 11340 KiB；未识别出明确归属于 SimpleDocker 面板的独立内部安装目录。仅发现固件自带 Docker 管理/启动组件及历史恢复脚本备份，不能当作面板专属可清理文件。按名称和挂载来源的只读调查不等于完整卸载依赖审计，不能断言内部无任何相关设置。卸载面板预计不会显著释放内部闪存，不能解决当前 Mihomo 44.44 MiB 程序的内部空间缺口。未停止或删除任何容器；R6 联合试停不变。初次 Docker top 参数不受固件 ps 支持，随后通过进程文件读取成功取得实际程序尺寸。

## 追加：完全无 USB 原生化研究（第一阶段）

用户优先选择完全无 USB 方案。现场只读确认现行 Mihomo Meta v1.19.30 linux arm64，Go 1.26.6，with_gvisor；系统存在 gzip 和 xz。内部可用 11340 KiB，规则目录 572 KiB，恢复目录 64 KiB。MemAvailable 263164 KiB，SwapTotal 262140 KiB，SwapFree 234236 KiB，当前 Swap 使用 27904 KiB。读取现行二进制至电脑进行离线压缩的操作被安全检查拦截，未获得实测 gzip/xz/UPX 尺寸。

公开发布镜像显示同版本 linux-arm64 gzip 包约 17.0 MB（十进制），仍超过内部容量；此为公开包参考，不是当前二进制的实测压缩结果。来源：https://sourceforge.net/projects/mihomo.mirror/files/v1.19.30/ 。UPX 官方支持 ARM64 Linux ELF，但现行固件上的兼容性和最终体积待测。参考 https://github.com/upx/upx 。

目标是将可持久化程序压缩包控制在约 7–8 MiB，并为规则、配置、写入及系统保留空间；候选仅离线评估。若压缩仍过大，才评估源码精简，保留现行协议、DNS、TUN 模式及 IPv6 功能，不擅自去掉 with_gvisor。采用内部压缩包启动时解压至 tmpfs 的设计，需要计入解压内存、程序驻留及无外置 Swap 的峰值；必须避免启动依赖外网下载。R17 独立安全防护不得依赖 Mihomo 或 USB。当前 R6 联合试停不变，未复制程序至闪存、未切换网络、未关闭 Swap、未删除容器或拔盘。

## 追加：2026-12-02 XZ 与 UPX 离线实际压缩测试

在电脑端 MCP1 隔离临时目录下载官方 Mihomo v1.19.30 ARM64 gzip 发布包，GitHub 资产 SHA-256 校验通过。解压后为 46596222 字节 ARM64 ELF，与当前运行程序长度相同，但未比对生产程序 SHA-256，不能断言二进制完全相同。公开样本 SHA-256：b9456718a8955364b9a77c80f74dca49ded10f071c1c6b4513a0ea68a3d87a50。

| 方法 | 字节 | MiB | 验证 |
| --- | ---: | ---: | --- |
| 原始 | 46596222 | 44.438 | ARM64 ELF |
| 官方 gzip | 16965828 | 16.180 | 官方资产校验，解压成功 |
| XZ -6 | 11328624 | 10.804 | 解压逐字节一致 |
| XZ -9e | 11225896 | 10.706 | 解压逐字节一致 |
| UPX 5.2.0 --best --lzma | 10807900 | 10.307 | UPX -t 通过 |

UPX 官方 Windows 工具资产 SHA-256 校验通过；第一次组合任务超时，保留已得到的 XZ 数据，第二次使用同一公开样本成功完成 UPX，未运行压缩后的 ARM64 程序。UPX 结构完整性通过不代表 BE7000 内核及实际代理业务兼容。

内部可用 11340 KiB（11.074 MiB）。XZ -9e 后仅剩 0.368 MiB，不足现有规则目录 572 KiB；UPX 后剩 0.767 MiB，再计入规则目录后仅剩 0.208 MiB，且未计入配置、R17、启动脚本、文件系统开销和安全余量。两种方案均不适合直接写入生产闪存。下一步评估保持现行功能的精简构建及压缩，目标 7–8 MiB，另需评估无 USB Swap 的内存稳定性。不擅自裁剪现行功能或更改闪存分区。测试未修改 BE7000、未替换程序、未停止服务；R6 联合试停不变。

## 追加：保持功能的 Mihomo 精简构建实验

官方 v1.19.30 Makefile 已采用 CGO_ENABLED=0、with_gvisor、-trimpath、-w -s -buildid=，因此常规去符号/调试信息不是新增节省来源。公开 ARM64 ELF 的构建元数据确认 with_gvisor、trimpath、CGO_ENABLED=0、linux/arm64。参考 https://github.com/MetaCubeX/mihomo/blob/v1.19.30/Makefile 。电脑端原先没有 Go；现已将 Go 1.26.6 官方 Windows amd64 ZIP（74954710 字节）按官方 SHA-256 校验后解压到临时独立研究目录，未安装到系统 PATH。官方源码 tag v1.19.30 已取得，提交 ac017cdd246ce8bd547653d927e7bf77d7ee73d5；第二次构建确认工作树无修改。

实验候选保留完整源码及 with_gvisor，仅增加 -gcflags=all=-l（禁用内联），目标是实测是否减少体积；该参数可能影响性能，不代表生产可用，也不保证缩小。两次交叉编译尝试分别在总任务 180 秒和构建 145 秒限额时仍处于下载 Go 模块依赖阶段，均未生成已确认的候选 ELF，因此未执行候选 UPX 压缩或运行测试。保留已准备的工具链、源码与下载缓存，不将目标 7–8 MiB 标记为达成。此前官方样本 UPX 10.307 MiB 仍为最佳实测结果。后续应先完成依赖获取，再构建、压缩、比较大小和必要运行兼容性；如不达标，再按实际现行功能清单评估可选模块，不能假定删除 gVisor 或其他协议对业务无影响。未修改生产路由器、USB、Swap 或当前 R6 联合试停。

## 追加：完整功能精简构建与 UPX 实测完成

复用 Go 1.26.6、官方 v1.19.30 源码提交 ac017cdd246ce8bd547653d927e7bf77d7ee73d5 及已有缓存，独立执行 go mod download 成功退出 0。随后 GOPROXY=off 离线交叉编译，CGO_ENABLED=0、GOOS=linux、GOARCH=arm64、with_gvisor、-trimpath、-gcflags=all=-l、-ldflags=-s -w -buildid=（研究版版本标记），构建耗时 354.4 秒，成功退出 0；未修改源码、未删除协议模块。

| 项目 | 字节 | MiB |
| --- | ---: | ---: |
| 官方程序 | 46596222 | 44.44 |
| 无内联候选 | 41549950 | 39.63 |
| 官方程序 UPX | 10807900 | 10.307 |
| 无内联候选 UPX | 8864616 | 8.454 |

候选 ELF SHA256 c910e6a399c3995311b13c455d71a12abfa91993deba39e2bc54288734e16fa0；UPX 5.2.0 --best --lzma 成功，UPX -t 通过，压缩候选 SHA256 dda0eef18161aab1676ce1d0837fddd43ba4f0a8f8572548675f822b3464ad59。内闪可用 11340 KiB，扣除压缩候选及规则目录 572 KiB 后约余 2.06 MiB，未计配置、持久化和文件系统开销。接近但未达到 7–8 MiB 目标。禁用内联可能影响性能；UPX 完整性检查不代表实际 ARM64 路由器运行兼容性，尚未进行原生启动和真实业务测试。保留电脑端候选产物，未写入生产闪存、未替换现行 R3、未调整 R17、R6 试停或 Swap。后续优先确认候选的非生产运行能力和进一步空间优化，不擅自裁剪功能。

## 追加：2026-12-02 BE7000 RAM 原生基础兼容性测试

MCP1 创建测试目录的 SSH 操作被安全检查拦截，随后用户自行 SSH 登录并在电脑 PowerShell 上传候选程序至 /tmp/mihomo-native-test-manual/mihomo。第一次因在路由器 shell 执行 Windows scp 命令而未上传成功，测试因文件不存在退出并输出 ROLLBACK_CLEANUP_COMPLETE；随后用户重新建目录、正确上传。文件大小 8864616 字节，SHA256 与此前压缩候选一致（SHA256_OK）。/tmp 确认为 tmpfs。用户回传原生执行结果：Mihomo Meta v1.19.30-study-noinline linux arm64 with go1.26.6 unknown time，Use tags: with_gvisor。独立配置仅 loopback mixed-port 38889、MATCH,DIRECT，TUN 与 DNS 监听禁用；-t 配置解析成功，NATIVE_BASIC_TEST_COMPLETE。MemAvailable 测试前 247684 KiB，测试后 248436 KiB；此为短时快照，不代表常驻内存需求或无 Swap 稳定性。确认压缩候选可在 BE7000 宿主机原生执行、解析独立配置，不代表 TUN、实际协议及长期业务兼容性通过。候选仍在 RAM 临时目录，未写内部闪存、未替换生产 R3、未修改 R17 或 R6 试停。下一步仅隔离本地监听与直接请求测试，超时退出，清理专属临时文件，不启用 TUN 或改变生产网络。

## 追加：2026-12-02 RAM 隔离原生代理运行验收

用户通过 SSH 执行已上传候选程序的隔离测试。SHA256 校验及版本、配置解析在前一阶段已成功。此次保持现有 R3 运行，候选只监听 127.0.0.1:38889，TUN 与 DNS 监听禁用，独立 MATCH,DIRECT 配置，30 秒超时保护。通过显式本地 HTTP 代理请求百度，TEST_HTTP=200；日志确认 Mixed(http+socks) proxy listening at: 127.0.0.1:38889，TCP 百度 443 命中 Match using DIRECT。输出 NATIVE_PROXY_TEST_COMPLETE 和 ROLLBACK_CLEANUP_COMPLETE，脚本等待限时实例结束并清理专属 /tmp 目录。未额外读取测试后进程表或内存，不能断言清理后资源数值。

| 指标 | 实测 |
| --- | ---: |
| 测试前 MemAvailable | 247512 KiB（241.71 MiB） |
| 运行中 MemAvailable | 151896 KiB（148.34 MiB） |
| 可用内存变化 | -95616 KiB（-93.375 MiB） |
| 请求 HTTP 状态 | 200 |

结论：8.454 MiB UPX 精简候选在 BE7000 宿主机上原生启动、解析配置并成功转发隔离 DIRECT 请求，基础运行兼容性通过。系统可用内存变化不是候选进程 RSS，也不是无外置 Swap 状态下的内存评估；未验证 SOCKS 实际请求、生产 Reality/XHTTP、DNS 分流、TUN 或 IPv6 业务、持续性能及重启持久化。未修改内部闪存、生产配置、防火墙及现有服务；R6 联合试停未主动干预。下一阶段建议使用不接管生产路由的隔离配置验证实际所需协议和 DNS，再评估 TUN、R17 原生化及无 USB/Swap 的稳定性。测试候选电脑端文件保留，RAM 测试目录已由脚本清理。

## 追加：2026-12-03 联合隔离测试准备阶段中止

用户本地 SSH 执行联合验证脚本。启动前 MemAvailable 246136 KiB，候选 SHA256_OK，生产 VLESS 节点对象读取及两份 MRS 规则库复制成功。生成独立 API 随机认证密钥时固件缺少 od 命令（-ash: od: not found），因此在创建测试配置及启动候选进程前退出。ROLLBACK_CLEANUP_COMPLETE，清理后 MemAvailable 254088 KiB。没有执行生产网络配置修改，未主动干预现有服务或 R6 试停。尚未验证生产协议连接、DNS、规则加载及匹配。下一次可先确认 openssl rand 支持，再以其生成独立随机密钥，保持原隔离边界及回滚；不记录认证信息或节点配置。

## 追加：2026-12-03 原生协议、DNS、MRS 联合隔离验证通过

用户本地执行修订后的隔离测试，OpenSSL 随机密钥生成成功（取代固件缺失的 od）。候选 SHA256 校验通过，生产 VLESS 节点对象只读导入，两个现有 MRS 文件复制至专属 RAM 目录，独立实例成功启动。仅回环代理和认证 API，无 TUN 或 DNS 服务监听，不修改生产路由、防火墙及系统 DNS。未主动干预 R3、R17、R6 联合试停。

| 验收指标 | 实测 |
| --- | --- |
| 国内域名规则数 | 111097 |
| 国内 IP 规则数 | 9651 |
| 百度 A DNS | Status=0，脚本统计应答3 |
| Google A DNS | Status=0，脚本统计应答8 |
| Google AAAA DNS | Status=0，脚本统计应答8 |
| 国内及国外 HTTPS 请求 | 均 HTTP 200 |
| 国内域名规则 DIRECT 命中 | 1 |
| 国内 IP 规则 DIRECT 命中 | 0 |
| VLESS 路径日志命中 | 2 |
| 候选 VmRSS | 50560 KiB（49.375 MiB） |
| 候选 VmHWM | 50880 KiB（49.6875 MiB） |
| 候选 VmSwap | 0 KiB |
| 候选 Threads | 8 |
| MemAvailable 启动前 | 237488 KiB（231.92 MiB） |
| MemAvailable 运行期间 | 186236 KiB（181.87 MiB） |
| MemAvailable 回滚后 | 249484 KiB（243.64 MiB） |
| SwapFree 运行期间及回滚后 | 233468 KiB |
| 看门狗 | GUARD_NOT_TRIGGERED |
| 回滚 | ISOLATED_TEST_FINISHED / ROLLBACK_CLEANUP_COMPLETE |

结论：候选程序在独立配置中成功加载实际生产 VLESS 节点及两份生产 MRS 文件，代表性 DNS 查询及国内外 HTTPS 请求成功，域名规则匹配及 VLESS 路径得到日志支持。此次使用重建的代表性 DNS 策略，不等同于完整生产 DNS 配置；未独立核对上游 DNS 实际出站路径或应答每条记录类型；AAAA 查询成功不代表实际 IPv6 连接通过；IP 规则加载但未命中。未专项验证 Reality 握手细节、备用 XHTTP、TUN、长期负载、无外置 Swap 或重启持久化。回滚输出及内存恢复支持清理成功，但未单独检查残余监听和生产业务连续性，不能声称独立实测家庭零断网。候选仍保留电脑端；RAM 测试目录由脚本清理。后续优先评估隔离 IP 规则实际命中与 TUN 安全测试方案、完整功能对照和内存预算，再决定切换，不改变现有 R6 试停时间表。

## 追加：2026-12-03 第一阶段补充验收配置检查失败

用户只读检查生产 DNS 结构：DNS 与 IPv6 DNS 启用，默认解析器、主解析器、域名分流及代理节点专用解析器存在。随后本地运行候选隔离测试，SHA256_OK，完整 DNS 对象读取成功，确认 enhanced-mode=redir-host、respect-rules=false，测试 DNS 监听关闭。候选配置校验输出 CONFIG_CHECK_FAILED，未启动常驻隔离代理；退出码与具体错误日志未输出，日志随专属临时目录自动清理，因此根因未确定。启动前 MemAvailable 239768 KiB，清理后 247636 KiB，SwapFree 233468 KiB；ROLLBACK_CLEANUP_COMPLETE、TEST_PORTS_RELEASED。未执行生产配置修改或 R3/R17/R6 服务变更。IP 实际命中、完整 DNS 及 IPv6 数据验收仍待完成。下一步仅复现配置检查，记录退出码与脱敏错误类别；不猜测配置依赖、不修改生产 DNS、不上传真实配置或原始日志。

## 追加：2026-12-03 配置解析专项诊断

用户本地复现配置检查失败，退出码 1；报错 yaml: line 17: found unknown escape character。回滚完成，MemAvailable 247676 KiB。未启动隔离代理，未修改生产配置。依据 JSON-C 的斜杠转义行为和 Go YAML 已知兼容性问题（https://github.com/yaml/go-yaml/issues/245），初步怀疑 jsonfilter 对 JSON 对象重新序列化时产生合法 JSON 但解析器不接受的斜杠转义。该假设尚未在本设备修复复测确认；拟仅对临时配置的真实斜杠转义进行规范化，保持其余转义及配置语义，先做配置校验。未执行新一轮运行测试，R6 联合试停不变。

## 追加：2026-12-03 JSON 转义兼容修复通过

用户本地复测，SHA256_OK，DNS_SLASH_ESCAPES_BEFORE=9；规范化真实斜杠转义后 DNS_LISTENER_DISABLED，CONFIG_CHECK_EXIT=0、CONFIG_CHECK_PASSED。回滚完成，MemAvailable 从 236208 KiB 到 244032 KiB，SwapFree 233468 KiB。结果支持此前 JSON 转义兼容性根因判断。仅验证配置解析；未启动常驻实例，生产 IP 规则实际匹配、完整 DNS 对象实际运行、IPv6 数据尚待测试。没有主动修改生产配置或服务，R6 联合试停不变。

## 追加：2026-12-03 第一阶段完整 DNS 与 IP 规则运行验证

用户本地运行修复后的隔离脚本，SHA256、JSON 转义规范化、完整生产 DNS 对象导入（仅关闭测试监听）、配置校验及独立实例启动均成功。DNS 查询 Status=0：百度 A 2、Google A 8、Google AAAA 8、米家 API A 3。国内 IPv4/IPv6 的 cn-ip DIRECT 分别实际命中 1 次，国外 IPv6 VLESS 路径命中 1 次。国内 IPv4 HTTPS HTTP 404、curl 退出 0、0.086287 秒，连接及 HTTP 交换成功；国内 IPv6 HTTP 000、curl 退出 60、0.067235 秒，进入 TLS 证书验证但失败，不能认定完整 HTTPS 通过；国外 IPv6 HTTP 000、curl 退出 28、3.002335 秒，超时，尚未证明实际 IPv6 出站成功。DNS 调试日志计数国内 2、国外 4、米家 2，仅证明查询活动，不独立证明上游实际出站路径。候选 VmRSS 50776 KiB、VmHWM 51480 KiB、VmSwap 0、Threads 9；MemAvailable 启动前 235896 KiB、运行中 180668 KiB、回滚后 244928 KiB；SwapFree 运行中及回滚后 233468 KiB。GUARD_NOT_TRIGGERED、STAGE1_TEST_FINISHED、ROLLBACK_CLEANUP_COMPLETE、TEST_PORTS_RELEASED。未主动修改生产服务或网络设置，R6 试停不变。第一阶段主要功能通过但未全部验收；下一步使用证书匹配的 IPv6 目标并适当延长单项连接时限，和现行生产路径对照以区分既有线路限制与候选差异；完整 DNS 上游路径证据仍待核实。未独立实测全家网络连续性，未进入 TUN 测试。

## 追加：2026-12-03 第一阶段 IPv6 与 DNS 专项功能验收

用户本地执行剩余问题专项测试。现行生产 R3 国外 IPv6 HTTPS HTTP 200、TLS_VERIFY=0、curl exit 0、1.894763 秒；候选国内 IPv6 HTTPS HTTP 404、TLS_VERIFY=0、curl exit 0、0.096082 秒；候选国外相同 IPv6 目标 HTTPS HTTP 200、TLS_VERIFY=0、curl exit 0、5.835742 秒。显式 IPv6 CONNECT 得到日志支持，候选国内 IPv6 DIRECT 与国外 IPv6 VLESS 分别命中 1 次。百度、Google DNS Status=0，调试日志确认实际选用国内阿里云 DoH 与国外 Cloudflare DoH；配置标签 DIRECT 8、VLESS 1。上游选择已验证，实际逐包出站未独立抓包确认，不把标签和日志视为完整传输路径证明。候选国外 IPv6 此次耗时比现行 R3 多 3.940979 秒、约 3.08 倍，单次对照不能归因于编译优化或判定长期性能下降，列为最终性能验收项；按用户要求不重复测速。

MemAvailable 启动前 238916 KiB、运行中 183376 KiB、清理后 247004 KiB，清理后 SwapFree 233468 KiB。GUARD_NOT_TRIGGERED、TARGETED_TEST_FINISHED、ROLLBACK_CLEANUP_COMPLETE。未主动修改生产配置、未停止服务，未独立监控家庭网络连续性。第一阶段专项功能验收通过，保留上述性能和 DNS 传输证据限制。下一阶段研究 TUN 网络命名空间隔离能力，仅在明确隔离边界及回滚后启动测试；不依赖 auto-route=false 单独保证隔离，不改生产策略路由、不干预 R6 联合试停。

## 追加：2026-12-03 第二阶段 TUN 独立命名空间初测

用户本地确认 /dev/net/tun 可用，生产 stack=mixed；固件无 unshare，但 ip netns 可用。临时网络命名空间实际创建成功，宿主与测试 netns 标识不同，候选进程在测试命名空间启动，TUN UP、MTU 1400、mixed、auto-route=false、auto-redirect=false，IPv4/IPv6 地址均存在。测试路由指向独立 TUN，源地址为 TUN 自身 IPv4 地址。离线 UDP DNS 查询未获得应答，TCP DNS 应答 0 字节；TUN 数据往返尚未验收，不能据此判定候选协议栈故障。候选 VmRSS 44084 KiB、VmHWM 45216 KiB、VmSwap 0；MemAvailable 测试前 234420 KiB、运行中 184760 KiB、清理后 241376 KiB；清理后 SwapFree 233468 KiB。看门狗未触发，测试命名空间删除及临时目录清理成功。未主动修改宿主生产路由、现有服务、R6 试停；未独立监测全家网络连续性。后续仅针对数据往返缺口，拟采用两个封闭命名空间及仅在测试命名空间内创建的 veth，模拟客户端入站；不连接宿主 LAN/WAN，若 veth 不支持即退出。新拓扑尚未实测，不进入生产迁移。

## 追加：2026-12-03 TUN 双命名空间数据测试

用户本地运行双隔离命名空间及 veth 测试，DUAL_NAMESPACE_ISOLATION_OK、ISOLATED_CLIENT_READY、ISOLATED_FORWARDING_READY。UDP DNS 未收到应答、TCP DNS 应答 0 字节。TUN RX/TX 各 2 包 96 字节，接口错误及丢包计数均 0；仅证明接口双向包活动，未验证应用层通信。MemAvailable 启动前 238640 KiB、运行中 189232 KiB、回滚后 245040 KiB，回滚后 SwapFree 233468 KiB。看门狗未触发，ROLLBACK_CLEANUP_COMPLETE。未主动改变生产服务、宿主机路由或 R6 试停。核对官方 v1.19.30 go.mod 及 sing-tun v0.4.22 stack_system.go、stack_mixed.go，mixed 使用 system TCP、gVisor UDP。后续建议关闭测试 DNS 劫持，另设封闭的真实本地 DNS 应答端，通过仅存在于实验命名空间的 ingress policy route 验证实际透明转发，避免把 DNS 内置应答与 TUN 数据路径混为一谈；方案尚未实测。若失败，保留阶段未验收状态，不进入生产切换。

## 追加：2026-12-03 三命名空间本地应答端准备中止

用户本地运行三命名空间隔离测试，TRIPLE_NAMESPACE_ISOLATION_OK。候选启动前的独立 dnsmasq/UDP 查询基线未获得应答，LOCAL_DNS_SERVICE_UNCONFIRMED、查询被限时终止。未启动候选 Mihomo，未执行本轮 TUN 转发，不能将失败归因于候选 TUN。MemAvailable 启动前 241816 KiB、清理后 248584 KiB，SwapFree 233468 KiB，ROLLBACK_CLEANUP_COMPLETE。未主动修改生产网络或服务，R6 试停不变。下一步拟改用无 DNS 依赖的离线 TCP/UDP 固定载荷 Echo 测试，先确认一次实验端点直连再验证 TUN；尚未编译或运行该辅助程序。

## 追加：2026-12-03 第二阶段 mixed TUN 隔离透明转发通过

用户本地编译 ARM64 TCP/UDP Echo 工具（2228386 字节），与 8864616 字节候选程序上传 RAM；首次因辅助工具缺失而在启动前退出并自动清理。最终实测 SHA256_OK、TRIPLE_NAMESPACE_ISOLATION_OK、ECHO_SERVER_READY、ECHO_BASELINE_PASS。候选 mixed TUN 原生启动，实验 ingress 策略路由确认客户端目标经独立 table 4200 和实验 TUN。经 TUN 后 tcp4 PASS、udp4 PASS、TUN_ECHO_PASS，Mihomo 日志分别确认 TCP 和 UDP 命中 DIRECT。证明封闭实验网络内 IPv4 TCP（system）和 UDP（gVisor）透明转发成功，不依赖 DNS 服务或互联网。

MemAvailable 启动前 234664 KiB、运行中 186396 KiB、清理后 245524 KiB；清理后 SwapFree 233468 KiB。GUARD_NOT_TRIGGERED、TUN_ECHO_TEST_FINISHED、ROLLBACK_CLEANUP_COMPLETE。未主动修改宿主生产路由或现有服务，不干预 R6 联合试停；未独立监测家庭网络连续性。阶段二按既定离线 IPv4 TCP/UDP 验收范围通过，不代表 TUN IPv6 转发、TUN DNS 劫持、QUIC、完整生产透明代理或长期性能验收通过；这些保留至正式迁移验收，不重复已通过的实验。下一阶段设计 R3 原生启动、守护、故障恢复及持久化，复用现行独立恢复机制，仍不切换生产服务、不写内部闪存。正式迁移前须完成完整配置依赖与回滚方案、资源预算及剩余生产功能验收。
