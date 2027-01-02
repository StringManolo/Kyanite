# needs: curl
echo nginx42 > index.html
printf 'pid %s/pid;\nerror_log %s/err;\nevents {}\nhttp { access_log off; server { listen 127.0.0.1:40115; root %s; } }\n' $PWD $PWD $PWD > n.conf
nginx -c $PWD/n.conf || { cat err; false; }
sleep 2
curl -fsS http://127.0.0.1:40115/ | grep -x nginx42 || { cat err; false; }
