// obs-websocket v5 につなぐ小さな部品。BroadcastCustomEvent で、リモコン（utachaoh_remote）とやりとりする。
// request() で OBS への要求も送れる（部長を動かすのに使う）。つながったら onReady() を呼ぶ。
// 接続先とパスワードは config.js の OBS_WS（config.example.js を写して作る。パスワード入りなので git に入れない）。
function obsLink(onEvent, onReady = () => {}) {
  let ws = null, ready = false;
  const pending = {};
  function connect() {
    ws = new WebSocket(OBS_WS.url);
    ws.onmessage = async ev => {
      const m = JSON.parse(ev.data);
      if (m.op === 0) {  // Hello → Identify（General のイベントだけ購読。CustomEvent はここに入る）
        const d = { rpcVersion: 1, eventSubscriptions: 1 };
        if (m.d.authentication) {
          const { salt, challenge } = m.d.authentication;
          d.authentication = await sha256b64((await sha256b64(OBS_WS.password + salt)) + challenge);
        }
        ws.send(JSON.stringify({ op: 1, d }));
      } else if (m.op === 2) { ready = true; onReady(); }
      else if (m.op === 7 && pending[m.d.requestId]) { pending[m.d.requestId](m.d.responseData || {}); delete pending[m.d.requestId]; }
      else if (m.op === 5 && m.d.eventType === "CustomEvent") onEvent(m.d.eventData);
    };
    ws.onclose = () => { ready = false; setTimeout(connect, 3000); };
  }
  connect();
  let seq = 0;
  return {
    request(type, data = {}) {
      if (!ready) return Promise.resolve({});
      const id = "q" + (++seq);
      ws.send(JSON.stringify({ op: 6, d: { requestType: type, requestId: id, requestData: data } }));
      return new Promise(res => { pending[id] = res; });
    },
    broadcast(data) {
      if (!ready) return;
      ws.send(JSON.stringify({ op: 6, d: { requestType: "BroadcastCustomEvent", requestId: "b" + (++seq), requestData: { eventData: data } } }));
    },
  };
}

async function sha256b64(s) {
  if (crypto.subtle) {
    const buf = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(s));
    return btoa(String.fromCharCode(...new Uint8Array(buf)));
  }
  return sha256Fallback(s);
}

// crypto.subtle が使えない環境向けの SHA-256（結果は base64。avatar_bucho/index.html と同じ）
function sha256Fallback(str) {
  const K = [0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2];
  const bytes = Array.from(new TextEncoder().encode(str)), l = bytes.length * 8;
  bytes.push(0x80); while (bytes.length % 64 !== 56) bytes.push(0);
  for (let i = 7; i >= 0; i--) bytes.push(Math.floor(l / 2 ** (i * 8)) & 0xff);
  let H = [0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19];
  const r = (x, n) => (x >>> n) | (x << (32 - n));
  for (let o = 0; o < bytes.length; o += 64) {
    const w = [];
    for (let i = 0; i < 16; i++) w[i] = (bytes[o+i*4] << 24) | (bytes[o+i*4+1] << 16) | (bytes[o+i*4+2] << 8) | bytes[o+i*4+3];
    for (let i = 16; i < 64; i++) {
      const s0 = r(w[i-15], 7) ^ r(w[i-15], 18) ^ (w[i-15] >>> 3), s1 = r(w[i-2], 17) ^ r(w[i-2], 19) ^ (w[i-2] >>> 10);
      w[i] = (w[i-16] + s0 + w[i-7] + s1) | 0;
    }
    let [a, b, c, d, e, f, g, h] = H;
    for (let i = 0; i < 64; i++) {
      const t1 = (h + (r(e, 6) ^ r(e, 11) ^ r(e, 25)) + ((e & f) ^ (~e & g)) + K[i] + w[i]) | 0;
      const t2 = ((r(a, 2) ^ r(a, 13) ^ r(a, 22)) + ((a & b) ^ (a & c) ^ (b & c))) | 0;
      [h, g, f, e, d, c, b, a] = [g, f, e, (d + t1) | 0, c, b, a, (t1 + t2) | 0];
    }
    H = H.map((v, i) => (v + [a, b, c, d, e, f, g, h][i]) | 0);
  }
  const out = []; H.forEach(v => out.push((v >>> 24) & 255, (v >>> 16) & 255, (v >>> 8) & 255, v & 255));
  return btoa(String.fromCharCode(...out));
}
