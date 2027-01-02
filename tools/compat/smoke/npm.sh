export npm_config_cache=$PWD/cache npm_config_update_notifier=false
npm init -y
npm install --no-audit --no-fund express@5.1.0 typescript@5.9.3 vite@7.1.12
cat > s.js <<'J'
const app = require('express')();
app.get('/', (q, r) => r.send('express42'));
const s = app.listen(0, async () => { console.log(await (await fetch('http://127.0.0.1:' + s.address().port)).text()); s.close(); });
J
node s.js | grep -x express42
echo 'const n: number = 42; console.log(n);' > t.ts
npx --no-install tsc t.ts
node t.js | grep -x 42
mkdir web
echo '<script type="module" src="./m.js"></script>' > web/index.html
echo 'document.title = "vite42";' > web/m.js
npx --no-install vite build web
grep -rq vite42 web/dist
