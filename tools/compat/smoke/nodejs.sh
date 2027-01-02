cat > a.js <<'J'
const http = require('http'), crypto = require('crypto');
const s = http.createServer((q, r) => r.end(crypto.createHash('sha256').update('x').digest('hex').slice(0, 4)));
s.listen(0, async () => { console.log(await (await fetch('http://127.0.0.1:' + s.address().port)).text()); s.close(); });
J
node a.js | grep -x 2d71
