# Tesseract Docker infrastructure

Docker Compose environment for building and running the Tesseract ROS 2 playground with MoveIt and RViz.

## Setup

Docker, Docker Compose, and a working X11 session are required.

```sh
export CURRENT_UID="$(id -u):$(id -g)"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
```

`XAUTHORITY` must point to an existing X11 authorization file.

## Build

Build the shared `tesseract_ros2_moveit:jazzy-0.35` image:

```sh
docker compose build tesseract_ros2_moveit
```

Build the playground workspace:

```sh
docker compose run --rm tesseract_ros2_moveit \
  bash -lc 'colcon build --packages-up-to tesseract_ros2_playground'
```

## Run

Start RViz and the planning server:

```sh
docker compose up -d robot_rviz planning_server
```

Send a one-shot planning request:

```sh
docker compose run --rm planning_client
```

Open a temporary interactive shell:

```sh
docker compose run --rm tesseract_ros2_moveit bash
```

Stop the services, or remove all project containers:

```sh
docker compose stop robot_rviz planning_server
docker compose down
```

## Compose layout

- `compose.yaml` merges the runtime and build models.
- `compose.build.yaml` defines the shared Dockerfile build.
- `compose.run.yaml` defines the runtime services and reusable configuration.

## TODO

- [x] Separate image-build and runtime Compose configuration.
- [x] Run the client, server, and robot RViz in separate services.
- [ ] Add a Compose service that builds everything from `workspace/src`.
- [ ] Create a custom planning server with a TrajOpt profile.
- [ ] Publish `tesseract_ros2_playground` on GitHub.
- [ ] Add a Tesseract environment-monitor playground.
- [ ] Support sending planner profiles from the client.
- [ ] Add dynamic collision objects to the scene.
- [ ] Add a Q&A section to the Tesseract repository.
