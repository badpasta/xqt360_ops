# xQT360 网络监控系统

基于 **Telegraf + InfluxDB v2 + Grafana** 的办公网络监控方案，部署于 `xQT-OFFICE03-NETMONITOR` (Debian 12)。

本文档回答：系统如何架构、如何操作、如何排错。

## 目录

- [架构](#架构)
- [技术选型](#技术选型)
- [监控能力](#监控能力)
- [目录结构](#目录结构)
- [快速操作](#快速操作)
- [安全](#安全)
- [主机信息](#主机信息)
- [故障排查](#故障排查)
- [已知问题](#已知问题)
- [密码汇总](#密码汇总)

## 架构

```mermaid
flowchart TB
    subgraph HOST["xQT-OFFICE03-NETMONITOR (Debian 12 / 10.8.0.12)"]
        direction LR
        T[Telegraf<br/>1.38.4] -->|写入| I[InfluxDB v2<br/>127.0.0.1:8086]
        I -->|读取| G[Grafana 13.0.1<br/>127.0.0.1:3000]
    end

    subgraph PROBES["采集探针"]
        P1[ICMP Ping]
        P2[HTTP Response]
        P3[SNMP Poll<br/>community: public]
    end

    T --> P1
    T --> P2
    T --> P3

    subgraph TARGETS["监控目标"]
        GW[10.8.0.254 网关]
        VPN[vpn_01]
        WEB[google.com]
        DEV[内网设备<br/>交换机/防火墙/AC]
    end

    P1 --> GW
    P1 --> VPN
    P2 --> WEB
    P3 --> DEV

    USER[管理员] -->|SSH Tunnel<br/>localhost:13000| G
```

## 技术选型

| 对比维度 | Telegraf + InfluxDB + Grafana | Prometheus 全家桶 |
|---------|------------------------------|-------------------|
| 资源占用 | **低** (二进制单进程，~30MB RAM) | 较高 (多组件各自运行) |
| SNMP 支持 | 内置 `inputs.snmp`，直接配 OID | 需额外 `snmp_exporter` + generator |
| 配置复杂度 | TOML 文件，人工可读 | YAML + 多组件联动 |
| 存储模型 | InfluxDB 时序引擎，Flux 查询 | Prometheus TSDB，PromQL |
| 适用场景 | 中小规模、快速上手 | 大规模、K8s 生态 |

**决策依据**: 主机为单机部署（15GB RAM），监控目标为办公室有限设备（<20 台），优先考虑 **低资源占用**和**单进程简单运维**。Telegraf 一个二进制覆盖 ping/http_response/snmp 三种采集模式，无需额外 exporter。

## 监控能力

### 1. 外部服务探测 (ICMP + HTTP)

- **ICMP Ping**: 延迟、丢包率、TTL
- **HTTP Response**: 响应时间、状态码
- 目标通过 `telegraf/targets.yaml` 定义

当前目标:

| 类型 | 目标 | 间隔 |
|------|------|------|
| Ping | 10.8.0.254 (网关) | 30s |
| Ping | vpn_01 (VPN 服务器) | 60s |
| HTTP | https://www.google.com | 60s |

### 2. 内网设备监控 (SNMP)

- **防火墙/网关**: 接口带宽、状态、错误/丢包统计
- **交换机**: 接口统计、生成树状态、VLAN
- **Aruba AC**: AP 在线数、客户端数、信道数、WLAN 分布

SNMP community: `public`

## 目录结构

```
docs/monitoring/
  README.md                           ← 本文档 (总纲)
  telegraf/
    telegraf.conf                     ← 主配置 (agent + influxdb 输出)
    targets.yaml                      ← 监控目标定义 (人工编辑入口)
    ping.conf                         ← ICMP 探测
    http_response.conf                ← HTTP 探测
    snmp-firewall.conf                ← 防火墙 SNMP
    snmp-switches.conf                ← 交换机 SNMP
    snmp-aruba-ac.conf                ← Aruba AC SNMP
  influxdb/
    setup.sh                          ← InfluxDB 初始化脚本
  grafana/
    provisioning/
      datasources/influxdb.yaml       ← InfluxDB 数据源
      dashboards/default.yaml         ← Dashboard 自动加载
    dashboards/                       ← Dashboard JSON (待创建)
  discovery/
    discover.sh                       ← SNMP 设备发现脚本 (待部署)
    discovery-results.md              ← 设备清单
  scripts/                            ← 辅助脚本
```

## 快速操作

### 验证系统状态

```bash
# 三服务是否都在运行
systemctl status influxdb telegraf grafana-server --no-pager | grep Active

# 数据是否在写入
influx query --token tzmm.98765-admin-token --org xqt360 \
  'from(bucket:"network_metrics") |> range(start: -5m) |> filter(fn: (r) => r._measurement == "ping") |> limit(n: 3)'

# Grafana 是否正常
curl -s http://127.0.0.1:3000/api/health
```

### 添加监控目标

编辑 `/etc/telegraf/telegraf.d/targets.yaml`，在 `icmp_targets` 或 `http_targets` 下添加条目，然后:

```bash
systemctl reload telegraf
```

### 添加 ICMP 目标示例

```yaml
icmp_targets:
  - name: "new-target"
    host: "192.168.1.1"
    interval: "60s"
    tags:
      role: router
```

### 访问 Grafana

```bash
ssh -N -L 13000:127.0.0.1:3000 xQT-OFFICE03-NETMONITOR
# 浏览器打开 http://localhost:13000
# 用户名: admin / 密码: tzmm.98765
```

### 服务管理

```bash
systemctl status influxdb telegraf grafana-server
systemctl restart telegraf          # 重载配置后重启采集
journalctl -u telegraf -f           # 查看采集日志
```

### 查询数据 (CLI)

```bash
influx query --token tzmm.98765-admin-token --org xqt360 \
  'from(bucket:"network_metrics") |> range(start: -15m) |> filter(fn: (r) => r._measurement == "ping")'
```

## 安全

| 措施 | 状态 |
|------|------|
| UFW 默认拒绝入站 | ✅ active |
| InfluxDB 绑定 127.0.0.1 | ✅ |
| Grafana 绑定 127.0.0.1 | ✅ |
| SSH 仅允许 10.8.0.0/24 | ✅ |
| 所有密码: `tzmm.98765` | — |

## 主机信息

| 属性 | 值 |
|------|-----|
| Hostname | debian |
| IP | 10.8.0.12/24 |
| OS | Debian 12 (bookworm) |
| 访问 | `ssh xQT-OFFICE03-NETMONITOR` (经 vpn_01 反向隧道) |

详见 [主机文档](../hosts/xQT-OFFICE03-NETMONITOR.md)

## 故障排查

### 数据不写入 InfluxDB

```bash
# 查看 Telegraf 日志中的错误
journalctl -u telegraf --no-pager -n 50 | grep -iE "error|fail|warn"

# 测试 Telegraf 配置是否有效
telegraf --config /etc/telegraf/telegraf.conf \
  --config-directory /etc/telegraf/telegraf.d \
  --test --input-filter ping 2>&1 | head -20

# 验证 InfluxDB token
influx auth list --token tzmm.98765-admin-token
```

### 服务启动失败

```bash
# 依赖顺序: influxdb → telegraf, influxdb → grafana
systemctl start influxdb && sleep 3
systemctl start telegraf grafana-server

# 查看启动失败的详细原因
journalctl -xeu influxdb --no-pager -n 20
```

### SNMP 采集无响应

```bash
# 手动测试 SNMP 连通性
snmpget -v2c -c public -t 10 10.8.0.254 .1.3.6.1.2.1.1.1.0

# 检查 Telegraf SNMP 采集日志
journalctl -u telegraf --no-pager | grep -i snmp

# 确认 SNMP community 配置
grep community /etc/telegraf/telegraf.d/snmp-*.conf
```

### Grafana 无法访问

```bash
# 确认端口监听
ss -tlnp | grep 3000

# 确认本地隧道
# 在本机: ssh -N -L 13000:127.0.0.1:3000 xQT-OFFICE03-NETMONITOR

# 重置 admin 密码
echo "tzmm.98765" | grafana cli admin reset-admin-password --password-from-stdin
```

## 已知问题

1. **SNMP 采集待验证**: MIB 安装后 CLI 工具超时，Telegraf `inputs.snmp` 轮询中，需观察 `journalctl -u telegraf` 日志
2. **Dashboard 待创建**: 首次登录 Grafana 后通过 UI 创建，导出 JSON 提交到 `grafana/dashboards/`
3. **10.8.0.1-8 设备未知**: 未响应 SNMP，需现场确认或通过管理交换机查询
4. **Aruba OID 待验证**: 当前使用 WLSX-MIB (Controller)，如为 Instant 需切换 WLSR-MIB

## 密码汇总

所有系统使用统一密码: `tzmm.98765`

| 系统 | 用户名 | 用途 |
|------|--------|------|
| SSH | root | 主机登录 |
| InfluxDB | admin | 数据库管理 |
| Grafana | admin | Web 控制台 |
| SNMP | (community) | 设备只读 |
