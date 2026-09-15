FROM ghcr.io/tesseract-robotics/tesseract_ros2:jazzy-0.35

ARG ROS_DISTRO=jazzy
ARG CURRENT_UID=1000:1000

USER root

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        python3-colcon-common-extensions \
        python3-rosdep \
        python3-vcstool \
        ros-${ROS_DISTRO}-joint-state-publisher-gui \
        ros-${ROS_DISTRO}-moveit \
        ros-${ROS_DISTRO}-moveit-setup-assistant \
        ros-${ROS_DISTRO}-rmw-cyclonedds-cpp \
        ros-${ROS_DISTRO}-robot-state-publisher \
        ros-${ROS_DISTRO}-ros2-control \
        ros-${ROS_DISTRO}-ros2-controllers \
        ros-${ROS_DISTRO}-ur-description \
        ros-${ROS_DISTRO}-xacro \
    && rm -rf /var/lib/apt/lists/*

RUN user_id="${CURRENT_UID%%:*}" \
    && group_id="${CURRENT_UID##*:}" \
    && existing_user="$(getent passwd "${user_id}" | cut -d: -f1)" \
    && existing_group="$(getent group "${group_id}" | cut -d: -f1)" \
    && if [ -z "${existing_group}" ]; then \
         groupadd --gid "${group_id}" tesseract; \
         existing_group=tesseract; \
       fi \
    && if [ -n "${existing_user}" ]; then \
         usermod --login tesseract \
                 --home /home/tesseract \
                 --gid "${group_id}" \
                 "${existing_user}"; \
       else \
         useradd --uid "${user_id}" \
                 --gid "${group_id}" \
                 --home-dir /home/tesseract \
                 --shell /bin/bash \
                 tesseract; \
       fi \
    && install -d -o "${user_id}" -g "${group_id}" /home/tesseract

USER tesseract
