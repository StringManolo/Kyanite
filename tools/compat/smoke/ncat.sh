ncat -l 127.0.0.1 40112 --recv-only > out &
sleep 2
echo ncat42 | ncat --send-only 127.0.0.1 40112
wait
grep -x ncat42 out
