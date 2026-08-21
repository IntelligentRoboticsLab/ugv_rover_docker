#!/usr/bin/env bash
set -euo pipefail

source /opt/ros/humble/setup.bash
cd /home/ws/ugv_ws

if [[ ! -d src ]]; then
  echo "Missing ROS workspace source directory: /home/ws/ugv_ws/src" >&2
  exit 1
fi

rosdep update
rosdep install --from-paths src --ignore-src --rosdistro humble -r -y

if command -v colcon-clean >/dev/null 2>&1; then
  colcon clean workspace -y
else
  rm -rf build install log
fi

# Build sequentially to keep memory use predictable on the Jetson.
colcon build --cmake-args -Wno-dev \
  --packages-select cartographer costmap_converter_msgs explore_lite \
  --executor sequential
colcon build --cmake-args -Wno-dev \
  --packages-select openslam_gmapping slam_gmapping \
  --executor sequential
colcon build --cmake-args -Wno-dev \
  --packages-select ldlidar rf2o_laser_odometry robot_pose_publisher teb_msgs \
  --executor sequential
colcon build --cmake-args -Wno-dev \
  --packages-select ugv_base_node ugv_interface ugv_bringup ugv_chat_ai \
    ugv_description ugv_gazebo ugv_nav ugv_slam ugv_tools ugv_vision \
    ugv_web_app \
  --executor sequential

chmod +x src/ugv_else/vizanti/vizanti_server/scripts/*.py
colcon build --cmake-args -Wno-dev \
  --packages-select vizanti vizanti_cpp vizanti_demos vizanti_msgs vizanti_server \
  --executor sequential

test -f install/setup.bash
echo "Workspace build completed successfully."
