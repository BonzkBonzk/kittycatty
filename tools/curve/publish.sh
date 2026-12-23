#!/bin/bash
# 内容在 publish.py（Windows 和 Linux 通用）；这个只是让旧的指令照样能用
exec python3 "$(dirname "$0")/publish.py" "$@"
