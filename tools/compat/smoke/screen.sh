screen -dmS k /bin/bash -c 'echo 42 > out; sleep 2'
sleep 3
grep -x 42 out
