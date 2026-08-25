#!/usr/bin/env bash
set -euo pipefail

# ROS-generated setup scripts reference optional variables and are not safe to
# source while Bash's nounset option is enabled.
set +u
source /opt/ros/humble/setup.bash
set -u

if [[ ! -d /home/ws/ugv_ws/src ]]; then
  echo "Workspace mount is missing: /home/ws/ugv_ws/src" >&2
  exit 1
fi

if [[ "${1:-}" == "--healthcheck" ]]; then
  /usr/sbin/sshd -T | grep -qx 'permitrootlogin yes'
  /usr/sbin/sshd -T | grep -qx 'passwordauthentication yes'
  test -d /opt/ugv_jetson
  test -e /dev/ttyTHS1
  pgrep -x sshd >/dev/null
  exit 0
fi

if [[ ! -f /home/ws/ugv_ws/install/setup.bash ]]; then
  echo "Workspace has not been built: install/setup.bash is missing" >&2
  exit 1
fi

set +u
source /home/ws/ugv_ws/install/setup.bash
set -u

for package in ugv_bringup ugv_description ugv_interface ugv_nav ugv_slam ugv_tools; do
  ros2 pkg prefix "${package}" >/dev/null
done

python3 -c 'import flask, pygame, requests, serial'

echo "ROS_DOMAIN_ID=${ROS_DOMAIN_ID:-unset}"
echo "UGV_MODEL=${UGV_MODEL:-unset}"
echo "LDLIDAR_MODEL=${LDLIDAR_MODEL:-unset}"

if [[ ! -e /dev/ttyTHS1 ]]; then
  echo "Jetson chassis serial device is missing: /dev/ttyTHS1" >&2
  exit 1
fi

python3 -c 'import os; assert any("ugv_jetson" in root for root, _, _ in os.walk("/")), "Upstream Jetson detection marker is missing"'
echo "Jetson chassis serial device detected: /dev/ttyTHS1"

echo "Rover software verification passed."
