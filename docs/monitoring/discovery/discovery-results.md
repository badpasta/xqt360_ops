# 10.8.0.0/24 网络设备清单

> **探测时间**: 2026-05-18 16:13 HKT
> **探测主机**: xQT-OFFICE03-NETMONITOR (10.8.0.12)
> **探测方法**: fping 存活扫描 + nmap 端口扫描 + SNMPv2c 探测 (community: public / tzmm.98765)

本文档记录办公室网段内所有在线设备的 MAC 地址、开放端口、SNMP 响应状态及角色推测。

## 目录

- [设备列表](#设备列表)
- [SNMP 状态](#snmp-状态)
- [推测架构](#推测架构)
- [SNMP 待解决](#snmp-待解决)

## 设备列表

| IP | MAC | 厂商 | 开放端口 | 设备角色 | 备注 |
|----|-----|------|----------|----------|------|
| 10.8.0.1 | 00:4e:35:c5:8e:92 | 未知 | 无常见端口 | 未知 | Ping 可达，无 SNMP 响应 |
| 10.8.0.2 | 20:a6:cd:c6:83:98 | 未知 | 无常见端口 | 未知 | Ping 可达，无 SNMP 响应 |
| 10.8.0.3 | d0:d3:e0:c5:26:32 | 未知 | 无常见端口 | 未知 | Ping 可达，无 SNMP 响应 |
| 10.8.0.4 | 24:f2:7f:c4:34:e4 | 未知 | 无常见端口 | 未知 | Ping 可达，无 SNMP 响应 |
| 10.8.0.5 | 38:17:c3:c5:06:3c | 未知 | 无常见端口 | 未知 | Ping 可达，无 SNMP 响应 |
| 10.8.0.6 | 38:17:c3:c5:07:46 | 未知 | 无常见端口 | 未知 | Ping 可达，无 SNMP 响应 |
| 10.8.0.7 | bc:9f:e4:c9:b2:c0 | 未知 | 无常见端口 | 未知 | Ping 可达，无 SNMP 响应 |
| 10.8.0.8 | 24:f2:7f:c4:34:7e | 未知 | 无常见端口 | 未知 | Ping 可达，无 SNMP 响应 |
| **10.8.0.12** | 00:e0:20:9f:c5:2b | - | 22 (SSH) | **本机** | 监控主机 |
| 10.8.0.250 | 44:1A:FA:D7:61:09 | New H3C Technologies | 22 (SSH) | 交换机/H3C 设备 | SSH 可达，SNMP 超时 |
| 10.8.0.251 | 00:0B:86:BE:A5:90 | Aruba (HPE) | 22, 80, 443, 8080 | **Aruba AC** | Web 管理界面 (HTTPS 302) |
| 10.8.0.252 | 20:4C:03:39:7E:AC | Aruba (HPE) | 22, 80, 443, 8080 | **Aruba AC** | Web 管理界面 (HTTPS 302) |
| 10.8.0.253 | 00:00:5E:00:01:01 | VRRP 虚拟 MAC | 22, 80, 443, 8080 | **Aruba VRRP VIP** | .251/.252 的虚拟 IP |
| 10.8.0.254 | 88:2A:5E:A8:6A:19 | New H3C Technologies | 22 (SSH) | **网关/防火墙/H3C** | 默认网关 |

## SNMP 状态

- **Community**: `public`（已确认，设备响应但 MIB 模块未识别）
- **tzmm.98765**: 所有设备无响应
- **工具**: snmpget/snmpwalk 在安装 snmp-mibs-downloader 后出现超时（疑似设备限速）
- **Telegraf snmp 输入**: 已配置 community `public`，等待首次采集验证

## 推测架构

```mermaid
flowchart TD
    INET[Internet] --> GW
    GW[10.8.0.254<br/>H3C 网关/防火墙] --> SW
    SW[10.8.0.250<br/>H3C 交换机?] --> AC1
    SW --> AC2
    SW --> OTHER[10.8.0.1-8<br/>终端/未知设备]

    AC1[10.8.0.251<br/>Aruba AC #1] --> VRRP
    AC2[10.8.0.252<br/>Aruba AC #2] --> VRRP
    VRRP[10.8.0.253<br/>VRRP VIP]

    MONITOR[10.8.0.12<br/>NETMONITOR] -.->|监控采集| SW
    MONITOR -.->|监控采集| GW
    MONITOR -.->|监控采集| VRRP
```

## SNMP 待解决

1. Aruba AC SNMP OID 需要进一步验证（WLSX-MIB vs WLSR-MIB）
2. H3C 设备需确认 SNMP 是否开启
3. .1-.8 设备身份未知，需现场确认或通过管理交换机 MAC 表查询
