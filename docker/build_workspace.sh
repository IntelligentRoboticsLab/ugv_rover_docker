#!/usr/bin/env bash
set -euo pipefail

# ROS-generated setup scripts reference optional variables and are not safe to
# source while Bash's nounset option is enabled.
set +u
source /opt/ros/humble/setup.bash
set -u
cd /home/ws/ugv_ws

if [[ ! -d src ]]; then
  echo "Missing ROS workspace source directory: /home/ws/ugv_ws/src" >&2
  exit 1
fi

# The image removes apt indexes to keep its layers small, so refresh them before
# rosdep attempts to install any remaining workspace dependencies.
apt-get update
rosdep update
# Gazebo and roslaunch belong to the excluded simulator package. cmake_modules
# is a stale ROS 1 manifest entry that rf2o does not use in CMake. Flask is
# already installed from docker/requirements.txt and verified separately.
rosdep install --from-paths src --ignore-src --rosdistro humble \
  --skip-keys "gazebo roslaunch cmake_modules python3-flask" -r -y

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
    ugv_description ugv_nav ugv_slam ugv_tools ugv_vision \
    ugv_web_app \
  --executor sequential

chmod +x src/ugv_else/vizanti/vizanti_server/scripts/*.py
colcon build --cmake-args -Wno-dev \
  --packages-select vizanti vizanti_cpp vizanti_demos vizanti_msgs vizanti_server \
  --executor sequential

test -f install/setup.bash
echo "Workspace build completed successfully."
