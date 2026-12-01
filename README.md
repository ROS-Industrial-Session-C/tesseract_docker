# Tesseract Docker infrastructure

Docker Compose environment for building and running the Tesseract ROS 2 playground with MoveIt and RViz.

## Planning UI (web)

After the images and the workspace are built, this starts the mock robot, the planning server and
the web UI on <http://localhost:8080>:

```sh
docker compose up -d simple_ur_cell_mock revised_planning_server \
  trajectory_conversion_service kinematics_service planning_web trajectory_executor
```

For setup and use, read
[the UI guide](https://github.com/ISW-IPA-Collaboration/revised_planning_client_py/blob/feature/ui-web-prototype/docs/README.md)
(in an imported workspace: `workspace/src/planning_playground/revised_planning_client_py/docs/README.md`).

## Setup

Docker, Docker Compose, and a working X11 session are required.

```sh
export CURRENT_UID="$(id -u):$(id -g)"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
```

`XAUTHORITY` must point to an existing X11 authorization file.

Import the workspace repositories. Do this before any `docker compose` command: `compose.yaml`
includes files from these repositories.

```sh
vcs import workspace/src < example_UR.repos
```

## Build

Build the shared `tesseract_ros2_moveit:jazzy-0.35` image:

```sh
docker compose build tesseract_ros2_moveit
```

Build the images defined in the other repositories (SSH agent required, see their docker folders):

```sh
docker compose build revised_planning_server planning_web
docker compose build simple_ur_cell_mock
docker compose --profile descriptions build simple_ur_cell_descriptions
```

Build the playground workspace:

```sh
docker compose --profile tools run --rm workspace_builder
```

## Run

Start the mock robot, the planning server and RViz:

```sh
docker compose up -d simple_ur_cell_mock revised_planning_server robot_rviz
```

Legacy playground server:

```sh
docker compose up -d legacy_robot_rviz planning_server
```

Start the trajectory conversion service:

```sh
docker compose up -d trajectory_conversion_service
```

The Python revised planning client needs this service and the planning server. Nothing starts them
for it, so start them first.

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
docker compose stop robot_rviz revised_planning_server trajectory_conversion_service trajectory_executor
docker compose down
```

## Real robot

The revised planning server starts no `ros2_control`. It follows `JOINT_STATE_TOPIC`
(`/joint_states` in the server's `docker/.env`), so the same service works with the mock and the
real robot. Start the real driver instead of the mock, never both:

```sh
docker compose stop simple_ur_cell_mock
ROBOT_IP=<ip> docker compose up -d simple_ur_cell_real
docker compose up -d --force-recreate revised_planning_server
```

A driver running on the host works too.

## Compose layout

`compose.yaml` only includes other files. Each repository keeps its service definitions in its own
docker folder, which also works on its own.

| Included file | Services |
| --- | --- |
| `revised_planning_server/docker/compose.yaml` | `revised_planning_server`, `trajectory_conversion_service`, `kinematics_service`, `robot_rviz` |
| `revised_planning_client_py/docker/compose.yaml`, merged with `compose/client.workspace.yaml` | `revised_planning_client_py`, `revised_planning_client_shell`, `planning_web`, `planning_ui`, `trajectory_executor` |
| `simple_ur_cell/docker/docker-compose.yml` | `simple_ur_cell_mock`, `simple_ur_cell_real`, `simple_ur_cell_descriptions` |
| `compose.run.yaml`, merged with `compose.build.yaml` | `tesseract_ros2_shell`, `tesseract_ros2_moveit`, `legacy_robot_rviz`, `planning_server`, `planning_client`, `revised_planning_client_cpp`, `workspace_builder` |

- Each included file reads the `.env` in its own folder. A variable exported in the shell applies
  to all of them, so set `ROS_DOMAIN_ID` there when changing it.
- `compose/client.workspace.yaml` mounts `workspace/` over the client image, so the client services
  run the code built in the workspace. Started from the client's own docker folder, they run the
  code copied into the image.
- The server runs the code copied into its image: rebuild it after a server change.
