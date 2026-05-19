# xQT-OFFICE03-NETMONITOR

> **主机名**: debian
> **IP**: 10.8.0.12/24（动态，可能变化）
> **OS**: Debian 12 (bookworm)
> **用途**: 办公室网络监控主机（Telegraf + InfluxDB + Grafana）

## 目录

- [连接方式](#连接方式)
- [隧道原理](#隧道原理)
- [故障排查](#故障排查)

## 连接方式

### 方式一：本地直接 SSH（需在同一网络）

```bash
ssh root@10.8.0.12
```

密码 `tzmm.98765`，或先配好公钥免密。

### 方式二：通过 vpn_01 反向隧道（推荐）

IP 变化也有效，依赖 autossh 维持的反向隧道。

```bash
ssh xQT-OFFICE03-NETMONITOR
```

等效手动命令：

```bash
ssh -J root@vpn_01.sys.ops.bj1.norte-ai.com root@127.0.0.1 -p 22222
```

### 方式三：从 vpn_01 直接连

在 vpn_01 上执行：

```bash
ssh -p 22222 root@127.0.0.1
```

## 隧道原理

```mermaid
sequenceDiagram
    participant N as NETMONITOR<br/>内网 10.8.0.12
    participant V as vpn_01<br/>公网 49.232.55.162

    Note over N: systemd 启动<br/>reverse-tunnel.service
    N->>V: autossh 建立反向隧道<br/>ssh -R 22222:localhost:22
    Note over V: 监听 127.0.0.1:22222

    Note over N,V: 管理员连接时
    Note right of V: ssh -J vpn_01<br/>root@127.0.0.1 -p 22222
    V->>N: 转发到 localhost:22
    Note over N: SSH 会话建立
```

关键参数：

| 组件 | 配置 | 效果 |
|------|------|------|
| autossh | 守护 SSH 进程 | 断开自动重连 |
| systemd | `reverse-tunnel.service` | 开机自启，崩溃 30s 后重启 |
| SSH | `ServerAliveInterval=30` + `ServerAliveCountMax=3` | 90s 内检测断线 |

IP 变化后隧道断开 → systemd 30 秒后重连 → 新隧道建立，端口不变。

## 故障排查

### 隧道断了，SSH 连不上

```bash
# 在 vpn_01 上检查端口是否在监听
ss -tlnp | grep 22222

# 如果端口不在，从 vpn_01 用备用方式连（需同网）
# 在 NETMONITOR 上检查服务状态
systemctl status reverse-tunnel
journalctl -u reverse-tunnel -n 50
```

### 重启隧道

```bash
systemctl restart reverse-tunnel
```

### 端口冲突

如果 22222 端口已被占用（极少发生），修改 `/etc/systemd/system/reverse-tunnel.service` 中的 `-R 22222:localhost:22` 为其他端口（>10000），然后：

```bash
systemctl daemon-reload && systemctl restart reverse-tunnel
```

同步更新：
- vpn_01 的连接命令（端口号）
- 本地 `~/.ssh/config` 中 `xQT-OFFICE03-NETMONITOR` 的 `Port`
