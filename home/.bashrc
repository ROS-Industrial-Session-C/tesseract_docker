# Load the ROS and Tesseract underlays once for each shell process tree.
if [[ -z "${TESSERACT_CONTAINER_ENV_SOURCED:-}" ]]; then
  export TESSERACT_CONTAINER_ENV_SOURCED=1

  source /opt/ros/jazzy/setup.bash
  source /opt/tesseract_qt/install/setup.bash
  source /opt/tesseract_ros2/install/setup.bash

  workspace_setup=/workspace/tesseract_playground_ws/install/setup.bash
  if [[ -f "${workspace_setup}" ]]; then
    source "${workspace_setup}"
  fi
  unset workspace_setup
fi


# enable color support of ls and also add handy aliases
if [ -x /usr/bin/dircolors ]; then
    test -r ~/.dircolors && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"
    alias ls='ls --color=auto'
    #alias dir='dir --color=auto'
    #alias vdir='vdir --color=auto'

    alias grep='grep --color=auto'
    alias fgrep='fgrep --color=auto'
    alias egrep='egrep --color=auto'
fi


# ls aliases
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'