# Image of the planning web UI (option B): the workspace image plus Viser (browser 3D view and
# controls) and trimesh/pycollada (to load the robot's mesh files). Built by compose.run.yaml.
ARG BASE_IMAGE=tesseract_ros2_moveit:jazzy-0.35
FROM ${BASE_IMAGE}

USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends python3-pip \
    && rm -rf /var/lib/apt/lists/* \
    && pip install --no-cache-dir --break-system-packages \
        viser==1.1.1 trimesh==5.2.2 pycollada==0.9.3
# For the trajectory executor, which runs this image: the status messages of a UR.
RUN apt-get update \
    && apt-get install -y --no-install-recommends ros-jazzy-ur-dashboard-msgs \
    && rm -rf /var/lib/apt/lists/*
USER tesseract
