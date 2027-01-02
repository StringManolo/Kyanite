# needs: unzip
echo z42 > f
zip -q a.zip f
rm f
unzip -q a.zip
grep -x z42 f
