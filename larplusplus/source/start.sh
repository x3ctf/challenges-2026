#!/bin/sh
set -eu
: "${FLAG:?FLAG must be set}"
printf '%s\n' "$FLAG" > /challenge/flag.txt
chmod 444 /challenge/flag.txt
unset FLAG
exec socat TCP-LISTEN:1338,reuseaddr,fork EXEC:'/bin/sh -c "/challenge/main | head -c 4096"',su=ctf,stderr
