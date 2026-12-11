#!/bin/bash

printf '%s' "$FLAG" > "/flag-$(head -c16 /dev/urandom | sha256sum | cut -d' ' -f1).txt"
unset FLAG
exec java -jar app.jar