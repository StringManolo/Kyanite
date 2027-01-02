# needs: ncat
ncat -lk 127.0.0.1 40113 &
sleep 2
nmap -sT -Pn -p 40113 127.0.0.1 > out || { cat out; false; }
grep -q '40113/tcp open' out || { cat out; false; }
