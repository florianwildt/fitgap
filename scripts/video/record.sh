#!/bin/zsh
# Record one scene of the "FITgap Video" simulator.
# Usage: scripts/video/record.sh start <de|en> <scene>   (blocks until stopped; run in the background)
#        scripts/video/record.sh stop
set -euo pipefail
cd "${0:A:h}/../.."
DEVICE=$(xcrun simctl list devices available | awk -F '[()]' 'index($0, "    FITgap Video (") == 1 {print $2; exit}')
case ${1:?start or stop} in
  start)
    mkdir -p ".local/video/raw/$2"
    exec xcrun simctl io "$DEVICE" recordVideo --codec=h264 --force ".local/video/raw/$2/$3.mov"
    ;;
  stop)
    pkill -INT -f "simctl io $DEVICE recordVideo" || true
    ;;
esac
