import {readFile,writeFile,unlink} from 'node:fs/promises';
import {execFileSync} from 'node:child_process';
const account = process.env.CLOUDFLARE_ACCOUNT_ID;
const token = process.env.CLOUDFLARE_API_TOKEN;
if (!/^[a-f0-9]{32}$/.test(account || '') || !token) throw Error('Cloudflare hesap kimliğini ve API token secret değerini ekle.');
const endpoint = 'https://api.cloudflare.com/client/v4/accounts/'+account+'/d1/database';
async function request(path, options) {
  const r = await fetch(endpoint+path,{...options,headers:{Authorization:'Bearer '+token,'Content-Type':'application/json'}});
  const body = await r.json();
  if (!r.ok || !body.success) throw Error('D1: '+body.errors?.map(e=>e.message).join(', '));
  return body.result;
}
const config = JSON.parse(await readFile('wrangler.jsonc','utf8'));
const db = config.d1_databases[0];
const matches = await request('?name='+encodeURIComponent(db.database_name));
const existing = matches.find(row=>row.name===db.database_name);
const remote = existing ?? await request('',{method:'POST',body:JSON.stringify({name:db.database_name})});
db.database_id = remote.uuid;
const file = 'wrangler.deploy.json';
await writeFile(file,JSON.stringify(config));
try {
  const run = args => execFileSync('npx',['--no-install','wrangler',...args,'--config',file],{stdio:'inherit'});
  run(['d1','migrations','apply',db.binding,'--remote']);
  run(['deploy']);
} finally {await unlink(file);}
