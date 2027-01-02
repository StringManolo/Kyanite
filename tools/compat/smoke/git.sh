git init -q r
cd r
echo one > f
git add f
git -c user.name=t -c user.email=t@t commit -qm first
echo two >> f
git diff | grep -q '^+two'
cd ..
git clone -q r c
grep -qx one c/f
git ls-remote https://github.com/StringManolo/Kyanite HEAD | grep -q HEAD
