# try.sh name mask flags frames script shots : one game on the core simulation
set -eo pipefail
b=$HOME/eversys08; d=$b/out; mkdir -p $d; src=$PWD
nice -n 15 timeout ${LIMIT:-110} $b/obj${KIND:-quick}/Vtbs +rom=$src/private/roms/$1.sms $2 $3 $4 "$5" "$6" $d/$1${TAG:-} 2>&1 | tail -${TAIL:-4}
