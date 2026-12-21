import {createServer} from 'node:http';
import {readFile} from 'node:fs/promises';
import {extname, resolve, sep} from 'node:path';
import {fileURLToPath} from 'node:url';

const root = fileURLToPath(new URL('../', import.meta.url));
const types = {html:'text/html', js:'text/javascript', css:'text/css', json:'application/json',
  glb:'model/gltf-binary', webp:'image/webp', jpg:'image/jpeg', png:'image/png', svg:'image/svg+xml', glsl:'text/plain'};

export function serve(port = 0) {
  const server = createServer(async (req, res) => {
    try {
      const url = new URL(req.url, 'http://localhost');
      const path = decodeURIComponent(url.pathname.slice(1));
      const name = url.pathname.endsWith('/') ? path+'index.html' : path;
      if (name.split('/').some(s => s.startsWith('.') || s === 'node_modules')) throw Error();
      const file = resolve(root, name);
      if (!file.startsWith(resolve(root)+sep)) throw Error();
      const body = await readFile(file);
      res.writeHead(200, {'Content-Type': (types[extname(file).slice(1)] || 'application/octet-stream')});
      res.end(body);
    } catch {
      res.writeHead(404).end();
    }
  });
  return new Promise((ok, fail) => server.once('error', fail).listen(port, '127.0.0.1', () => ok(server)));
}
if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const server = await serve(Number(process.argv[2] || 8080));
  console.log('PolyAqua at http://127.0.0.1:'+server.address().port);
}
