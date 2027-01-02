mkdir src && echo r42 > src/f
rsync -a src/ dst/
grep -x r42 dst/f
