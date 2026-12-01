# Tesseract Docker infrastructure

Docker Compose environment for building and running the Tesseract ROS 2 playground with MoveIt and RViz.

## Setup

Docker, Docker Compose, and a working X11 session are required.

```sh
export CURRENT_UID="$(id -u):$(id -g)"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
```

`XAUTHORITY` must point to an existing X11 authorization file.

Import the workspace repositories:

```sh
vcs import workspace/src < example_UR.repos
```

## Build

Build the shared `tesseract_ros2_moveit:jazzy-0.35` image:

```sh
docker compose build tesseract_ros2_moveit
```

Build the Python client image (`revised_planning_client_py/docker`, cloned over SSH):

```sh
docker compose build revised_planning_client_py
```

Build the playground workspace:

```sh
docker compose --profile tools run --rm workspace_builder
```

## Run

Start RViz and the planning server:

```sh
docker compose up -d robot_rviz revised_planning_server
```

Start the trajectory conversion service:

```sh
docker compose up -d trajectory_conversion_service
```

The Python revised planning client depends on this service. The client command
below uses `--no-deps`, so start the conversion service separately before running
the client.

C++ revised planning client:
```sh
docker compose run --rm --no-deps revised_planning_client_cpp
```

Python revised planning client (`trajectory_output` selects `legacy` or
`tesseract` Workbench messages). It runs in its own image, with the checkout in
`workspace/src/planning_playground/revised_planning_client_py` mounted; other clients
are given as a command (see its README):
```sh
docker compose run --rm --no-deps revised_planning_client_py
docker compose run --rm --no-deps revised_planning_client_py \
  ros2 launch revised_planning_client_py modify_scene_client.launch.py scene:=collision_scene
```

Open a temporary interactive shell:

```sh
docker compose run --rm tesseract_ros2_moveit bash
```

Stop the services, or remove all project containers:

```sh
docker compose stop robot_rviz revised_planning_server trajectory_conversion_service
docker compose down
```

## Compose layout

- `compose.yaml` merges the runtime and build models, and includes
  `revised_planning_client_py/docker/compose.yaml` from the workspace.
- `compose.build.yaml` defines the shared Dockerfile build.
- `compose.run.yaml` defines the runtime services and reusable configuration.
