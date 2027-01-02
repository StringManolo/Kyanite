top -b -n 1 > t
grep -q PID t
sleep 30 >/dev/null 2>&1 &
ps -ef | grep -q 'sleep 30'
