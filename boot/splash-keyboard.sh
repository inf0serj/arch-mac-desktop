#!/bin/sh
# Tells the password screen to show the field once there is a keyboard, or after 10 seconds.
i=0
while [ "$i" -lt 100 ]; do
  # Only real keyboards have both: "leds" is the Caps Lock light.
  grep -qs '^H: Handlers=.*kbd leds' /proc/bus/input/devices && break
  i=$((i + 1))
  sleep 0.1
done
exec /usr/bin/plymouth update --status=archmac-keyboard-ready
