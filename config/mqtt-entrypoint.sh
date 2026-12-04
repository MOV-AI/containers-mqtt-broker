#!/usr/bin/env bash
#
# mqtt-entrypoint.sh - Apply the MOV.AI opt-in settings, then start HiveMQ through the base entrypoint.
#
# MQTT_AUTH_ENABLED=true
#   Turns on the File RBAC extension and turns off the allow-all extension. Every client must then
#   log in with a user from the mounted credentials file. Unset or false: anonymous clients are
#   accepted, as in 1.2.2.
#
# MQTT_INFLUXDB_ENABLED=false
#   Turns off the InfluxDB extension, for stacks without an InfluxDB: otherwise it logs a warning at
#   every report (10 s). Unset or true: metrics are sent to influxdb:8086, as before.

set -euo pipefail

RBAC_DIR=/opt/hivemq/extensions/hivemq-file-rbac-extension
INFLUXDB_DIR=/opt/hivemq/extensions/hivemq-influxdb-extension
CREDENTIALS="$RBAC_DIR/conf/credentials.xml"

if [[ "${MQTT_AUTH_ENABLED:-false}" == "true" ]]; then
  # -f: a missing host file in a short-form bind mount is created as a directory by Docker/Compose
  if [[ ! -f "$CREDENTIALS" || ! -s "$CREDENTIALS" ]]; then
    echo "[mqtt-entrypoint][ERROR] MQTT_AUTH_ENABLED=true but $CREDENTIALS is missing, empty or not a regular file." >&2
    echo "[mqtt-entrypoint][ERROR] Mount a credentials file there (see README, \"Authentication\")." >&2
    exit 1
  fi
  if [[ ! -r "$CREDENTIALS" ]]; then
    echo "[mqtt-entrypoint][ERROR] MQTT_AUTH_ENABLED=true but $CREDENTIALS is not readable by UID $(id -u)." >&2
    echo "[mqtt-entrypoint][ERROR] The broker runs as UID 10000: make the file readable by it (see README, \"Authentication\")." >&2
    exit 1
  fi
  echo "[mqtt-entrypoint] Authentication on: File RBAC extension enabled, allow-all extension disabled"
  rm -f "$RBAC_DIR/DISABLED"
  # The base entrypoint removes the allow-all extension unless this is "true"
  export HIVEMQ_ALLOW_ALL_CLIENTS=false
else
  echo "[mqtt-entrypoint] Authentication off: anonymous clients are accepted"
  touch "$RBAC_DIR/DISABLED"
fi

if [[ "${MQTT_INFLUXDB_ENABLED:-true}" == "false" ]]; then
  echo "[mqtt-entrypoint] InfluxDB metrics off: InfluxDB extension disabled"
  touch "$INFLUXDB_DIR/DISABLED"
else
  rm -f "$INFLUXDB_DIR/DISABLED"
fi

exec /opt/docker-entrypoint.sh "$@"
