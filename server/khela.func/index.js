// খেলাঘর অনলাইন সার্ভার (Vercel)। খেলোয়াড়ের গোপন token দিয়েই পরিচয় যাচাই হয়।
globalThis.self ??= globalThis;
require('./khela.js');

const DB = 'https://njfjqewwpeehmedjoczf.supabase.co/rest/v1/rpc/';
const API_KEY = '@@KEY@@'; // প্রকাশ্য কী
const SECRET = process.env.KHELA_SECRET;
const BN = /[\u0985-\u09b9]/;
const BAD = 'চালটা ঠিক হয়নি।';

async function rpc(f, a) {
  const r = await fetch(DB + f, { method: 'POST', headers: { apikey: API_KEY, 'content-type': 'application/json' }, body: JSON.stringify(a) });
  const j = await r.json();
  if (!r.ok) throw j;
  return j;
}
const engine = (q) => JSON.parse(globalThis.khelaServe(JSON.stringify(q)));

const COUNTS = {
  ludo: [2, 3, 4], snakes: [2, 3, 4], boxes: [2, 3, 4], carrom: [2, 3, 4], naam: [2, 3, 4, 5, 6],
  chor: [4], callbridge: [4], c29: [4], guti: [2], bagh: [2], tic: [2], chess: [2],
};
const BOTS = ['রফিক', 'সুমি', 'টুটুল', 'মিনা', 'করিম'];

async function handle(text) {
  if (text.length > 4000) return [400, { message: BAD }];
  let body;
  try { body = JSON.parse(text); } catch { return [400, { message: BAD }]; }
  const { token, action, move } = body ?? {};
  if (typeof token !== 'string' || !['start', 'move', 'tick'].includes(action)) return [400, { message: BAD }];
  for (let i = 0; i < 5; i++) {
    const j = await rpc('kg_load', { p_key: SECRET, p_token: token, p_start: action === 'start' });
    let q, extra = {};
    if (action === 'start') {
      if (j.status === 'play') break; // আগেই শুরু হয়ে গেছে
      const h = j.players.length, n = COUNTS[j.game].find((c) => c >= h);
      if (!n) return [400, { message: 'এই খেলায় এতজন খেলা যায় না।' }];
      const bots = Array.from({ length: n - h }, (_, k) => h + k);
      q = { op: 'start', game: j.game, n, opts: { ...j.opts, _humans: h, _bots: bots }, bots, now: Date.now() };
      extra = { n, names: [...j.players.map((p) => p.name), ...BOTS.slice(0, n - h)] };
    } else {
      if (j.status !== 'play') break;
      q = { op: action, game: j.game, room: j.room, seat: j.seat, move: move ?? null, bots: j.bots, now: Date.now(), force: j.due === 0 };
    }
    let r;
    try { r = engine(q); } catch (e) {
      if (action !== 'move') throw e;
      console.error(e);
      return [400, { message: BAD }];
    }
    if (r.err) return [400, { message: r.err }];
    if (r.same) break;
    if (await rpc('kg_save', { p_key: SECRET, p_code: j.code, p_ver: j.ver, p: { ...r, ...extra } })) break;
    if (action === 'tick') break; // আরেকজন আগেই এগিয়ে দিয়েছে
  }
  return [200, await rpc('kg_poll', { p_token: token, p_ver: -1 })];
}

module.exports = async (req, res) => {
  res.setHeader('access-control-allow-origin', '*');
  res.setHeader('access-control-allow-headers', 'apikey, content-type');
  res.setHeader('cache-control', 'no-store');
  if (req.method === 'OPTIONS') return res.end('ok');
  let s = 500, b = { message: 'সার্ভারে সমস্যা হয়েছে, আবার চেষ্টা করুন।' };
  try {
    let text = '';
    for await (const c of req) { text += c; if (text.length > 9000) break; }
    [s, b] = await handle(text);
  } catch (e) {
    if (BN.test(e?.message ?? '')) [s, b] = [400, { message: e.message, code: e.code }];
    else console.error(e);
  }
  res.statusCode = s;
  res.setHeader('content-type', 'application/json; charset=utf-8');
  res.end(JSON.stringify(b));
};
