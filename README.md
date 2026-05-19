# xqt360 Ops

xQT360 办公室网络运维文档，覆盖网络拓扑、设备清单、监控系统和主机访问。

## 文档

| 文档 | 说明 |
|------|------|
| [网络拓扑](docs/cmdb/network-topology.md) | 三层架构：Internet → FortiGate → 核心交换机 → 办公网 |
| [设备清单](docs/cmdb/devices.md) | 交换机、AC、AP、防火墙的型号、版本与凭据 |
| [监控系统](docs/monitoring/README.md) | Telegraf + InfluxDB + Grafana 部署与操作指南 |
| [主机访问](docs/hosts/xQT-OFFICE03-NETMONITOR.md) | NETMONITOR 连接方式与反向隧道原理 |

## 网络概览

```
Internet → 运营商网关 (10.8.255.10) → FortiGate-100E (10.8.255.2) → H3C S5570S (10.8.0.254) → 办公网 10.8.0.0/24
```

| 网段 | 用途 |
|------|------|
| 10.8.0.0/24 | 办公终端、无线 AP、网络设备管理 |
| 10.8.255.0/24 | 防火墙—核心交换机三层互联 |
