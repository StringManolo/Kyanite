# needs: redis-tools
redis-server --port 40116 --bind 127.0.0.1 --daemonize yes --dir $PWD
sleep 2
redis-cli -p 40116 set k 42
redis-cli -p 40116 get k | grep -x 42
redis-cli -p 40116 shutdown nosave || true
