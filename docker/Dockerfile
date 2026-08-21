ARG BASE_IMAGE=nvidia/cuda:11.8.0-cudnn8-devel-ubuntu22.04
FROM ${BASE_IMAGE}

ARG DEBIAN_FRONTEND=noninteractive
ARG ROOT_PASSWORD

ENV LANG=en_US.UTF-8 \
    LC_ALL=en_US.UTF-8 \
    TZ=Europe/Amsterdam \
    UGV_MODEL=ugv_rover \
    LDLIDAR_MODEL=ld19

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# Base utilities, SSH access, and ROS build tooling.
RUN apt-get update && apt-get install -y --no-install-recommends \
      alsa-utils \
      build-essential \
      ca-certificates \
      cmake \
      curl \
      git \
      gnupg2 \
      locales \
      lsb-release \
      openssh-server \
      procps \
      python3-pip \
      python3-rosdep \
      python3-vcstool \
      software-properties-common \
      tzdata \
      usbutils \
      x11-apps \
      xauth \
    && locale-gen en_US en_US.UTF-8 \
    && update-locale LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8 \
    && ln -fs /usr/share/zoneinfo/${TZ} /etc/localtime \
    && dpkg-reconfigure -f noninteractive tzdata \
    && add-apt-repository -y universe \
    && rm -rf /var/lib/apt/lists/*

# ROS 2 Humble repository.
RUN curl -fsSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key \
    | gpg --batch --yes --dearmor -o /usr/share/keyrings/ros-archive-keyring.gpg \
    && chmod a+r /usr/share/keyrings/ros-archive-keyring.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu $(lsb_release -cs) main" \
       > /etc/apt/sources.list.d/ros2.list

# ROS and all rover-specific binary dependencies listed by the canonical
# IntelligentRoboticsLab/ugv_ws installation script.
RUN apt-get update \
    && (apt-get remove -y libopencv-dev || true) \
    && apt-get install -y --no-install-recommends \
      python3-colcon-clean \
      python3-colcon-common-extensions \
      ros-dev-tools \
      ros-humble-apriltag \
      ros-humble-apriltag-msgs \
      ros-humble-apriltag-ros \
      ros-humble-cartographer-ros \
      ros-humble-desktop \
      'ros-humble-depthai-*' \
      ros-humble-gazebo-ros-pkgs \
      ros-humble-imu-tools \
      'ros-humble-joint-state-publisher-*' \
      ros-humble-libg2o \
      ros-humble-map-msgs \
      ros-humble-nav2-bringup \
      ros-humble-nav2-costmap-2d \
      ros-humble-nav2-msgs \
      ros-humble-robot-localization \
      ros-humble-ros-gz \
      ros-humble-rosbridge-suite \
      'ros-humble-rtabmap-*' \
      ros-humble-usb-cam \
    && apt-get autoremove -y \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt /tmp/requirements.txt
RUN env -u HTTP_PROXY -u HTTPS_PROXY -u http_proxy -u https_proxy \
      python3 -m pip install --no-cache-dir -i https://pypi.org/simple \
      -r /tmp/requirements.txt

# Configure SSH. Host keys are generated at container startup so they are not
# shared by every image built from this Dockerfile.
RUN test -n "${ROOT_PASSWORD}" \
    && mkdir -p /var/run/sshd \
    && rm -f /etc/ssh/ssh_host_* \
    && sed -i 's/#\?PermitRootLogin .*/PermitRootLogin yes/' /etc/ssh/sshd_config \
    && sed -i 's/#\?PasswordAuthentication .*/PasswordAuthentication yes/' /etc/ssh/sshd_config \
    && sed -i 's/#\?X11Forwarding .*/X11Forwarding yes/' /etc/ssh/sshd_config \
    && sed -i 's/#\?X11UseLocalhost .*/X11UseLocalhost yes/' /etc/ssh/sshd_config \
    && sed -i 's/#\?X11DisplayOffset .*/X11DisplayOffset 10/' /etc/ssh/sshd_config \
    && echo "root:${ROOT_PASSWORD}" | chpasswd \
    && (rosdep init || true)

RUN mkdir -p /home/ws/ugv_ws \
    && printf '%s\n' \
      '# ROS 2 environment' \
      'case "$-" in' \
      '  *i*)' \
      '    source /opt/ros/humble/setup.bash' \
      '    if [ -f /home/ws/ugv_ws/install/setup.bash ]; then' \
      '      source /home/ws/ugv_ws/install/setup.bash' \
      '    fi' \
      '    ;;' \
      'esac' \
      >> /etc/bash.bashrc

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
COPY build_workspace.sh /usr/local/bin/build_workspace.sh
COPY verify_rover.sh /usr/local/bin/verify_rover.sh
RUN chmod 0755 \
      /usr/local/bin/entrypoint.sh \
      /usr/local/bin/build_workspace.sh \
      /usr/local/bin/verify_rover.sh

WORKDIR /home/ws/ugv_ws
EXPOSE 23

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["/usr/sbin/sshd", "-D", "-e", "-p", "23"]
