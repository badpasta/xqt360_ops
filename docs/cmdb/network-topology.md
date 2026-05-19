# 网络拓扑

> **最后更新**: 2026-05-19

## 目录

- [架构](#架构)
- [网段规划](#网段规划)
- [路由路径](#路由路径)

## 架构

```mermaid
flowchart TD
    INET[Internet]
    ISP[10.8.255.10<br/>运营商网关]

    INET --> ISP

    subgraph TRANSIT["传输网段 10.8.255.0/24"]
        FW[10.8.255.2<br/>FortiGate-100E<br/>v7.2.12]
    end

    ISP --> FW

    subgraph OFFICE["办公网段 10.8.0.0/24"]
        SW[10.8.0.254<br/>H3C S5570S-54S-EI<br/>核心交换机]
        POE[10.8.0.250<br/>H3C S5130S-28P-HPWR-EI<br/>PoE 交换机 ×2 堆叠]
        AC1[10.8.0.251<br/>Aruba 7005-US<br/>AC #1]
        AC2[10.8.0.252<br/>Aruba 7005-US<br/>AC #2]
        AP[10.8.0.1-8<br/>Aruba AP ×8]
        MONITOR[10.8.0.12<br/>NETMONITOR<br/>Debian 12]
    end

    FW -->|"10.8.255.1 (上行口)"| SW
    SW --> POE
    SW --> AC1
    SW --> AC2
    SW --> MONITOR
    POE -->|PoE 供电| AP

    AC1 <-.->|VRRP| AC2
```

## 网段规划

> 两个网段通过核心交换机三层互通，FortiGate 做 NAT 和安全策略

| 网段 | 用途 | 网关 |
|------|------|------|
| 10.8.0.0/24 | 办公终端、无线 AP、网络设备管理 | 10.8.0.254 (核心交换机) |
| 10.8.255.0/24 | 防火墙—核心交换机三层互联 | 10.8.255.2 (FortiGate) |

## 路由路径

到公网 (`8.8.8.8`) 的 traceroute：

```
 1. 10.8.0.254      H3C 核心交换机       <1ms
 2. 10.8.255.2      FortiGate-100E       <1ms
 3. 10.8.255.10     运营商网关            ~2ms
 4. ...             运营商骨干            ...
```

办公终端出站流程：终端 → 核心交换机 → FortiGate (SNAT) → 运营商网关 → Internet。
