#!/usr/bin/env bash

# Start the program in the background
exec "$@" &
pid1=$!

echo "PID: $pid1"

# Silence warnings from here on
exec >/dev/null 2>&1

# Read from stdin in the background and
# kill running program when stdin closes
exec 0<&0 "$(
    while read -r; do :; done
    kill -KILL $pid1
)" &
pid2=$!

# Forward termination signals to the running program
trap 'kill -KILL "$pid1" "$pid2" 2>/dev/null; exit 129' HUP
trap 'kill -KILL "$pid1" "$pid2" 2>/dev/null; exit 130' INT
trap 'kill -KILL "$pid1" "$pid2" 2>/dev/null; exit 143' TERM

# Wait for the program to exit
wait $pid1
ret=$?

# Clean up the stdin watcher
kill -KILL "$pid2" 2>/dev/null

exit $ret
