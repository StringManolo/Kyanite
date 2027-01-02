nc -l 127.0.0.1 40111 > out &
sleep 2
echo nc42 | nc -N 127.0.0.1 40111
wait
grep -x nc42 out
