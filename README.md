Helper containers for Tesseract Playground

Tesseract_ros2
```sh
CURRENT_UID="$(id -u):$(id -g)" docker compose up -d robot_rviz planning_server
```

Exec into the container
```sh
docker exec -it tesseract_ros2_moveit bash
```

Build the tesseract playground package
```sh
colcon build --packages-up-to tesseract_ros2_playground
```

Inside the container, build the packages in the ROS workspace
```sh
source /opt/ros/jazzy/setup.bash
source /workspace/tesseract_playground_ws/install/setup.bash
```

Start the robot visualization and planning server:
```sh
CURRENT_UID="$(id -u):$(id -g)" docker compose up -d robot_rviz planning_server
```

Trigger a one-shot planning request:
```sh
CURRENT_UID="$(id -u):$(id -g)" docker compose run --rm planning_client
```

Stop the long-running services:
```sh
CURRENT_UID="$(id -u):$(id -g)" docker compose stop robot_rviz planning_server
```

## TODO:
- [ ] create a build compose service that builds everything from the src
- [ ] create a custom_planning_server cpp and compose service that adds trajopt profile
- [ ] add tesseract_ros2_playground repo on github
- [ ] think of better staged containers
- [X] client, server and robot rviz in different compose services
- [ ] playground for tesseract env monitor
- [ ] think of possibilities to send profiles to the planner from the client
- [ ] dynamic collisions: add an object to the scene that moves in the scene (starter: two boxes)
- [ ] add Q&A section to tesseract repo
- [ ] use `bindf` in the host to mount volumes with other user permissions (avoid adding tesseract )

