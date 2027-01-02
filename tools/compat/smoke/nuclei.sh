# needs: python3
echo nuclei42 > index.html
python3 -m http.server 40114 --bind 127.0.0.1 &
sleep 3
cat > t.yaml <<'Y'
id: ky-smoke
info: {name: ky, author: ky, severity: info}
http:
  - method: GET
    path: ["{{BaseURL}}/"]
    matchers:
      - {type: word, words: [nuclei42]}
Y
nuclei -duc -ni -t t.yaml -u http://127.0.0.1:40114 > out || { cat out; false; }
grep -q ky-smoke out
