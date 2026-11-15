import { createApp } from './app.js';
import {createDispatch} from './dispatch.js';
import {readFileSync} from 'node:fs';

const port = Number(process.env.PORT ?? 3000);
if (!Number.isInteger(port) || port < 1 || port > 65535) throw new Error('PORT doit être un entier entre 1 et 65535.');
const content=JSON.parse(readFileSync(new URL('../data/content.json',import.meta.url),'utf8'));
const application=createDispatch({content});
const server = createApp({content,dispatch:application.dispatch});
server.requestTimeout=30000;server.headersTimeout=10000;
server.listen(port, process.env.HOST ?? '0.0.0.0', () => {
  console.log(`Lacruche.cd : http://localhost:${port} (${application.db.configured?'PostgreSQL':'démonstration'})`);
});
for (const signal of ['SIGINT', 'SIGTERM']) process.on(signal, () => server.close(async() => {await application.db.close();process.exit(0);}));

