#!/usr/bin/env bash
pkill -u "$USER" -x swayosd-server 2>/dev/null || true
sleep 0.2
nohup /usr/sbin/swayosd-server >"${XDG_RUNTIME_DIR:-/tmp}/swayosd-server.log" 2>&1 </dev/null &
