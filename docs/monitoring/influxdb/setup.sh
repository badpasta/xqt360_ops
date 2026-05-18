#!/bin/bash
# InfluxDB v2 initialization script
set -e

systemctl start influxdb
sleep 5

influx setup \
  --username admin \
  --password tzmm.98765 \
  --org xqt360 \
  --bucket network_metrics \
  --retention 90d \
  --token "tzmm.98765-admin-token" \
  --force

mkdir -p /etc/influxdb
cat > /etc/influxdb/token.env <<'EOF'
INFLUX_TOKEN=tzmm.98765-admin-token
INFLUX_ORG=xqt360
INFLUX_BUCKET=network_metrics
INFLUX_URL=http://localhost:8086
EOF
chmod 600 /etc/influxdb/token.env

echo "InfluxDB ready: $(curl -s http://127.0.0.1:8086/health)"
