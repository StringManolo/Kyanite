wget -q --tries=3 https://github.com/robots.txt -O page
grep -q "User-agent" page
