#!/usr/bin/env bash
# Start the containers for planning with the revised server and the simple_ur_cell mock, and start
# or restart either UI. Run it from anywhere. See "usage" below.
#
# "start" always begins from a clean state: restarting only some of the containers has left the
# robot missing (the kinematics service hung after the planning server was recreated).
#
#   ROS_DOMAIN_ID   default 0 (all containers get the same one)
#   MOCK=0          do not start the mock robot (something else publishes /joint_states)
#   READY=0         leave the mock straight up after start (planners often fail from there)
#   WEB_PORT        planning_web port, default 8080
#   PROGRAM         program the desktop planning_ui loads at start
#   ALLOW_EXECUTION 1: the trajectory executor may move the robot (default: it may not)
#   ROBOT           robots/<ROBOT>.yaml of the trajectory executor, default ur5e
set -euo pipefail

ROOT="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
SERVER_COMPOSE="$ROOT/workspace/src/planning_playground/revised_planning_server/docker/compose.yaml"
MOCK_COMPOSE="$ROOT/workspace/src/descriptions/simple_ur_cell/docker/docker-compose.yml"
RUN_COMPOSE="$ROOT/compose.run.yaml"
UI_RVIZ_CONFIG="package://tesseract_planning_kinematics/config/planning_ui.rviz"
SERVER_SERVICES=(revised_planning_server trajectory_conversion_service kinematics_service)

export CURRENT_UID="${CURRENT_UID:-$(id -u):$(id -g)}"
export ROS_DOMAIN_ID="${ROS_DOMAIN_ID:-0}"
# The compose files need these even when no window is opened.
HAS_DISPLAY="${DISPLAY:-}"
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
# Host groups for RViz's GPU access.
VIDEO_GID="${VIDEO_GID:-$(getent group video | cut -d: -f3 || true)}"
RENDER_GID="${RENDER_GID:-$(getent group render | cut -d: -f3 || true)}"
export VIDEO_GID="${VIDEO_GID:-44}" RENDER_GID="${RENDER_GID:-992}"

usage() {
  cat <<EOF
usage: $(basename "$0") <command>

  start         clean start: remove all of these containers, then start the mock robot, planning
                server, trajectory conversion, kinematics service, planning_web and the
                trajectory executor
  ready         move the MOCK robot to a bent pose, a good start for planning (start does this)
  web           start or restart only planning_web (http://localhost:${WEB_PORT:-8080}), and start
                the trajectory executor when it is not running
  ui            start or restart the desktop planning_ui, with its RViz
  executor      start or restart the trajectory executor. It moves the robot only if started with
                ALLOW_EXECUTION=1
  stop web|ui|executor
  status        what is running
  logs <name>   follow: mock server conversion kinematics rviz web ui executor
  down          stop and remove everything above

Typical: $(basename "$0") start     (after a code change in a UI: $(basename "$0") web)
EOF
}

server() { docker compose -f "$SERVER_COMPOSE" "$@"; }
mock() { docker compose -f "$MOCK_COMPOSE" "$@"; }
run() { docker compose -f "$RUN_COMPOSE" "$@"; }

running() { [[ "$(docker inspect -f '{{.State.Running}}' "$1" 2>/dev/null)" == "true" ]]; }

start_backend() {
  if [[ "${MOCK:-1}" == "0" ]]; then
    echo "Mock robot skipped (MOCK=0)."
  elif running simple_ur_cell_real; then
    echo "The real robot driver is running: mock robot not started."
  else
    mock up -d simple_ur_cell_mock
  fi
  server up -d "${SERVER_SERVICES[@]}"
}

# Run a ros2 command in the planning server container.
in_server() {
  docker exec revised_planning_server bash -c \
    "source /opt/revised_planning_server/install/setup.bash; $1" 2>/dev/null
}

# The UI shows the robot once joint states arrive and the kinematics service has the environment.
check_ready() {
  echo "Waiting for the robot ..."
  local attempt
  for attempt in {1..12}; do
    if in_server 'timeout 8 ros2 topic echo --once /joint_states' | grep -q 'position' &&
      in_server 'timeout 8 ros2 service call /planning_kinematics/get_kinematics_info tesseract_planning_kinematics_msgs/srv/GetKinematicsInfo' |
      grep -q 'success=True'; then
      echo "Ready: joint states arrive and the kinematics service has the robot."
      return 0
    fi
    sleep 3
  done
  echo "NOT ready. Try '$(basename "$0") start' again; see 'logs mock' and 'logs kinematics'." >&2
  return 1
}

# A bent pose to plan from (shoulder pan, lift, elbow, wrist 1-3, rad). Straight up, where the mock
# starts, is singular and TrajOpt often fails there. Only ever sent to the mock robot.
ready() {
  if [[ "${MOCK:-1}" == "0" ]] || running simple_ur_cell_real || ! running simple_ur_cell_mock; then
    echo "No mock robot (or the real driver is running): the arm is not moved."
    return 0
  fi
  echo "Moving the mock robot to the ready pose ..."
  local goal='{trajectory: {joint_names: [shoulder_pan_joint, shoulder_lift_joint, elbow_joint, wrist_1_joint, wrist_2_joint, wrist_3_joint], points: [{positions: [0.0, -1.5708, 1.5708, -1.5708, -1.5708, 0.0], time_from_start: {sec: 2}}]}}'
  if docker exec simple_ur_cell_mock bash -c "source /opt/ros/jazzy/setup.bash; timeout 30 ros2 action send_goal \
      /scaled_joint_trajectory_controller/follow_joint_trajectory control_msgs/action/FollowJointTrajectory '$goal'" 2>&1 |
    grep -q 'SUCCEEDED'; then
    echo "The mock robot is at the ready pose."
  else
    echo "Could not move the mock robot (planning still works from other poses). Try: $(basename "$0") ready" >&2
  fi
}

# Removes the containers first. Objects added to the server's scene are lost.
start() {
  down
  start_backend
  web
  check_ready
  if [[ "${READY:-1}" != "0" ]]; then ready; fi
}

warn_if_backend_down() {
  if ! running revised_planning_server || ! running revised_planning_server_kinematics; then
    echo "Note: the planning server or kinematics service is not running. Run: $(basename "$0") start"
  fi
}

# --force-recreate starts the UI, or restarts it with the current code and settings.
web() {
  warn_if_backend_down
  run up -d --no-deps --force-recreate planning_web
  echo "planning_web: http://localhost:${WEB_PORT:-8080} (about 15 s until the 3D scene is drawn)"
  # A running executor is left as it is: a motion may be going on.
  if ! running tesseract_trajectory_executor; then executor; fi
}

ui() {
  if [[ -z "$HAS_DISPLAY" ]]; then
    echo "DISPLAY is not set: planning_ui needs a desktop session. Use '$(basename "$0") web'." >&2
    exit 1
  fi
  warn_if_backend_down
  RVIZ_CONFIG_FILE="$UI_RVIZ_CONFIG" server up -d --no-deps robot_rviz
  run up -d --no-deps --force-recreate planning_ui
}

executor() {
  run up -d --no-deps --force-recreate trajectory_executor
  case "${ALLOW_EXECUTION:-}" in
    1 | true | yes) echo "Trajectory executor: EXECUTION ENABLED. It moves the robot when asked." ;;
    *) echo "Trajectory executor: execution disabled. To enable: ALLOW_EXECUTION=1 $(basename "$0") executor" ;;
  esac
}

stop() {
  case "${1:-}" in
    web) run rm -sf planning_web ;;
    ui) run rm -sf planning_ui; server rm -sf robot_rviz ;;
    executor) run rm -sf trajectory_executor ;;
    *) usage; exit 1 ;;
  esac
}

status() {
  docker ps -a --format '{{.Names}}\t{{.Status}}' |
    grep -E '^(simple_ur_cell_(mock|real)|revised_planning_server|tesseract_(planning_web|planning_ui|trajectory_executor))' |
    sort | column -t -s $'\t' || echo "Nothing is running."
}

logs() {
  local container
  case "${1:-}" in
    mock) container=simple_ur_cell_mock ;;
    server) container=revised_planning_server ;;
    conversion) container=revised_planning_server_trajectory_conversion ;;
    kinematics) container=revised_planning_server_kinematics ;;
    rviz) container=revised_planning_server_rviz ;;
    web) container=tesseract_planning_web ;;
    ui) container=tesseract_planning_ui ;;
    executor) container=tesseract_trajectory_executor ;;
    *) usage; exit 1 ;;
  esac
  docker logs --tail 100 -f "$container"
}

down() {
  run rm -sf planning_web planning_ui trajectory_executor
  server rm -sf robot_rviz "${SERVER_SERVICES[@]}"
  mock rm -sf simple_ur_cell_mock
}

case "${1:-}" in
  start | up) start ;;
  ready) ready ;;
  web) web ;;
  ui) ui ;;
  executor) executor ;;
  stop) stop "${2:-}" ;;
  status) status ;;
  logs) logs "${2:-}" ;;
  down) down ;;
  -h | --help | help | "") usage ;;
  *) usage; exit 1 ;;
esac
