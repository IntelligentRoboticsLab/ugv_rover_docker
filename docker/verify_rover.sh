#!/usr/bin/env bash
set -euo pipefail

source /opt/ros/humble/setup.bash

if [[ ! -d /home/ws/ugv_ws/src ]]; then
  echo "Workspace mount is missing: /home/ws/ugv_ws/src" >&2
  exit 1
fi

if [[ "${1:-}" == "--healthcheck" ]]; then
  pgrep -x sshd >/dev/null
  exit 0
fi

if [[ ! -f /home/ws/ugv_ws/install/setup.bash ]]; then
  echo "Workspace has not been built: install/setup.bash is missing" >&2
  exit 1
fi

source /home/ws/ugv_ws/install/setup.bash

for package in ugv_bringup ugv_description ugv_interface ugv_nav ugv_slam ugv_tools; do
  ros2 pkg prefix "${package}" >/dev/null
done

python3 -c 'import flask, pygame, requests, serial'

echo "ROS_DOMAIN_ID=${ROS_DOMAIN_ID:-unset}"
echo "UGV_MODEL=${UGV_MODEL:-unset}"
echo "LDLIDAR_MODEL=${LDLIDAR_MODEL:-unset}"

if [[ -e /dev/ttyTHS0 || -e /dev/ttyTHS1 ]]; then
  echo "Jetson serial device detected."
else
  echo "WARNING: no /dev/ttyTHS0 or /dev/ttyTHS1 device detected." >&2
fi

echo "Rover software verification passed."
