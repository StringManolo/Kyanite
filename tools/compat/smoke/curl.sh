curl -fsS --retry 3 https://github.com/robots.txt -o page
grep -q "User-agent" page
