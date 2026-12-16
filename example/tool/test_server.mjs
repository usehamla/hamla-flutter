// A stand-in Hamla server for trying in-app messages in this example with no
// account: it answers every sync with messages.json (four launch-checked
// messages recorded from a real Hamla server: a sheet, a band for the
// home_top slot, a one-question card and a push ask after a saved item),
// serves the frame runtime built from packages/hamla-sdk, and prints every
// event the app sends (also to events.log).
//
//   pnpm --filter @hamla/shared build && pnpm --filter @gethamla/sdk build   # once, from the repo root
//   node tool/test_server.mjs                                              # http://localhost:4545
//   flutter run                                                            # iOS simulator; Android emulator: --dart-define=HAMLA_API=http://10.0.2.2:4545
import { createServer } from 'node:http';
import { readFileSync, appendFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
const here = dirname(fileURLToPath(import.meta.url));
const answers = JSON.parse(readFileSync(join(here, 'messages.json'), 'utf8'));
const runtime = readFileSync(join(here, '../../../../hamla-sdk/dist/sdk-frame.js'));
const log = (line) => { console.log(line); appendFileSync(join(here, 'events.log'), line + '\n'); };
createServer((req, res) => {
  let body = '';
  req.on('data', (c) => (body += c));
  req.on('end', () => {
    if (req.method === 'GET' && req.url.startsWith('/sdk-frame.js')) {
      res.writeHead(200, { 'content-type': 'application/javascript', 'access-control-allow-origin': '*' });
      return res.end(runtime);
    }
    let json = {};
    try { json = JSON.parse(body || '{}'); } catch {}
    if (req.method === 'POST' && req.url === '/api/sdk/init') {
      const answer = answers[json.appSurface] ?? answers.ios_app;
      log(`${new Date().toISOString()} INIT ${json.appSurface} screen=${json.pageContext?.pageType} url=${json.pageContext?.url} slots=${JSON.stringify(json.slots)} caps=${JSON.stringify(json.capabilities)} theme=${JSON.stringify(json.app?.theme)}`);
      res.writeHead(200, { 'content-type': 'application/json' });
      return res.end(JSON.stringify(answer));
    }
    if (req.method === 'POST' && req.url === '/api/sdk/events') {
      for (const e of json.events ?? []) log(`${new Date().toISOString()} EVENT ${e.type} campaign=${e.campaignId ?? '-'} node=${e.nodeId ?? '-'} ${JSON.stringify(e.metadata ?? {})}`);
    } else if (req.method === 'POST') {
      log(`${new Date().toISOString()} ${req.url}`);
    }
    res.writeHead(200, { 'content-type': 'application/json' });
    res.end('{"success":true,"data":{}}');
  });
}).listen(4545, () => console.log('Hamla test server on http://localhost:4545'));
