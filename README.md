# Tesseract Docker infrastructure

Docker Compose environment for building and running the Tesseract ROS 2 playground with MoveIt and RViz.

## Planning UI (web)

`scripts/planning.sh start` starts the mock robot, the planning server and the web UI on
<http://localhost:8080>. For setup and use, read
[the UI guide](https://github.com/ISW-IPA-Collaboration/revised_planning_client_py/blob/feature/ui-web-prototype/docs/README.md)
(in an imported workspace: `workspace/src/planning_playground/revised_planning_client_py/docs/README.md`).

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

Build the playground workspace:

```sh
docker compose --profile tools run --rm workspace_builder
```

## Run

Start RViz and the planning server:

```sh
docker compose up -d robot_rviz planning_server
```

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

Send a one-shot planning request:
`--no-deps` to not start the upstream planning_server

```sh
docker compose run --rm --no-deps planning_client
```

Start the trajectory executor and keep it running. It stores the latest planned trajectory and
sends it to the active trajectory controller when asked. It moves the robot only when started with
`ALLOW_EXECUTION=1`:

```sh
ALLOW_EXECUTION=1 docker compose up -d trajectory_executor
```

See the revised_planning_client_py README for its checks.

C++ revised planning client:
```sh
docker compose run --rm --no-deps revised_planning_client_cpp
```

Python revised planning client (`trajectory_output` selects `legacy` or
`tesseract` Workbench messages):
```sh
docker compose run --rm --no-deps revised_planning_client_py
```

Open a temporary interactive shell:

```sh
docker compose run --rm tesseract_ros2_moveit bash
```

Stop the services, or remove all project containers:

```sh
docker compose stop robot_rviz planning_server trajectory_conversion_service trajectory_executor
docker compose down
```

## Real robot

To execute trajectories on the real robot, keep `revised_planning_server_real` running
(I was running the UR driver on the host). It replaces `revised_planning_server`, so stop that one
first; they use the same node names.

```sh
docker compose stop revised_planning_server
docker compose up -d revised_planning_server_real
```

It runs with `start_control:=false` (no fake `ros2_control`; the real driver provides the
controllers) and `joint_state_topic:=/joint_states` (the server's environment follows the
driver's joint states, so RViz shows the real arm).
[Update `revised_planning_server` to my branch version that has the `joint_state_topic` argument and
rebuild the workspace, otherwise the server ignores it and keeps showing the initial pose.]

## Compose layout

- `compose.yaml` merges the runtime and build models.
- `compose.build.yaml` defines the shared Dockerfile build.
- `compose.run.yaml` defines the runtime services and reusable configuration.
