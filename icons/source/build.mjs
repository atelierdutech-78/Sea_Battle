// Lance un serveur local. La page rend chaque taille dans un canvas, puis ce script écrit les fichiers.
import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { icon } from "./art.mjs";

const here = path.dirname(fileURLToPath(import.meta.url)), root = path.dirname(here);
const MAC = [16, 32, 64, 128, 256, 512, 1024], WIN = [16, 20, 24, 32, 40, 48, 64, 128, 256];

const page = `<!doctype html><meta charset="utf-8"><title>Icône Sea Battle</title>
<style>body{margin:0;padding:20px;font:14px system-ui;background:linear-gradient(90deg,#f2f2f2 50%,#222 50%)}div{display:flex;gap:14px;align-items:end;margin-bottom:16px}</style>
<div id="big"></div><div id="mac"></div><div id="win"></div><script type="module">
import {icon} from "/art.mjs";
async function render(variant,size){
  const img=new Image();img.src="data:image/svg+xml,"+encodeURIComponent(icon({variant,size,small:size<=32}));await img.decode();
  const c=document.createElement("canvas");c.width=c.height=size;const x=c.getContext("2d");x.drawImage(img,0,0,size,size);return c}
for(const v of ["mac","win"]){const c=await render(v,512);c.style.width="340px";big.append(c);
  for(const s of [16,24,32,48,64,128])document.getElementById(v).append(await render(v,s))}
window.build=async()=>{const out={mac:{},win:{}};
  for(const [v,l] of [["mac",${JSON.stringify(MAC)}],["win",${JSON.stringify(WIN)}]])for(const s of l){
    const c=await render(v,s);const raw=c.getContext("2d").getImageData(0,0,s,s).data;
    out[v][s]={png:c.toDataURL("image/png").split(",")[1],raw:s<=128?Array.from(raw):null}}
  return (await fetch("/save",{method:"POST",body:JSON.stringify(out)})).text()};
</script>`;

// ICNS : "ARGB" + chaque canal compressé en RLE (format de iconutil pour 16 et 32 px).
function argb(raw) {
  const out = [Buffer.from("ARGB")];
  for (const ch of [3, 0, 1, 2]) {
    const d = raw.filter((_, i) => i % 4 === ch), b = [];
    let i = 0, lit = [];
    const flush = () => { if (lit.length) { b.push(lit.length - 1, ...lit); lit = []; } };
    while (i < d.length) {
      let n = 1;
      while (n < 130 && d[i + n] === d[i]) n++;
      if (n >= 3) { flush(); b.push(n + 125, d[i]); i += n; }
      else { lit.push(d[i++]); if (lit.length === 128) flush(); }
    }
    flush(); out.push(Buffer.from(b));
  }
  return Buffer.concat(out);
}
function icns(m) {
  const png = s => Buffer.from(m[s].png, "base64");
  const parts = [["ic04", argb(m[16].raw)], ["ic11", png(32)], ["ic05", argb(m[32].raw)], ["ic12", png(64)], ["ic07", png(128)],
    ["ic13", png(256)], ["ic08", png(256)], ["ic14", png(512)], ["ic09", png(512)], ["ic10", png(1024)]].map(([t, d]) => {
    const h = Buffer.alloc(8); h.write(t); h.writeUInt32BE(d.length + 8, 4); return Buffer.concat([h, d]);
  });
  const body = Buffer.concat(parts), h = Buffer.alloc(8);
  h.write("icns"); h.writeUInt32BE(body.length + 8, 4);
  return Buffer.concat([h, body]);
}
// ICO : BMP 32 bits sous 256 px (compatibilité maximale), PNG à 256 px.
function dib(raw, s) {
  const row = Math.ceil(s / 32) * 4, b = Buffer.alloc(40 + s * s * 4 + row * s);
  b.writeUInt32LE(40, 0); b.writeInt32LE(s, 4); b.writeInt32LE(s * 2, 8); b.writeUInt16LE(1, 12); b.writeUInt16LE(32, 14);
  b.writeUInt32LE(s * s * 4 + row * s, 20);
  for (let y = 0; y < s; y++) for (let x = 0; x < s; x++) {
    const i = (y * s + x) * 4, o = 40 + ((s - 1 - y) * s + x) * 4;
    b[o] = raw[i + 2]; b[o + 1] = raw[i + 1]; b[o + 2] = raw[i]; b[o + 3] = raw[i + 3];
    if (raw[i + 3] === 0) b[40 + s * s * 4 + (s - 1 - y) * row + (x >> 3)] |= 128 >> (x & 7);
  }
  return b;
}
function ico(m) {
  const imgs = WIN.map(s => s === 256 ? Buffer.from(m[s].png, "base64") : dib(m[s].raw, s));
  const h = Buffer.alloc(6 + 16 * WIN.length); h.writeUInt16LE(1, 2); h.writeUInt16LE(WIN.length, 4);
  let off = h.length;
  WIN.forEach((s, i) => { const p = 6 + 16 * i; h[p] = h[p + 1] = s % 256; h.writeUInt16LE(1, p + 4); h.writeUInt16LE(32, p + 6);
    h.writeUInt32LE(imgs[i].length, p + 8); h.writeUInt32LE(off, p + 12); off += imgs[i].length; });
  return Buffer.concat([h, ...imgs]);
}

http.createServer((q, r) => {
  if (q.method === "POST" && q.url === "/save") {
    const parts = []; q.on("data", d => parts.push(d)).on("end", () => {
      const o = JSON.parse(Buffer.concat(parts));
      for (const v of ["mac", "win"]) {
        const dir = path.join(root, v === "mac" ? "macos" : "windows"); fs.mkdirSync(path.join(dir, "png"), { recursive: true });
        for (const s in o[v]) fs.writeFileSync(path.join(dir, "png", `icon_${s}.png`), Buffer.from(o[v][s].png, "base64"));
        fs.writeFileSync(path.join(here, `icon-${v}.svg`), icon({ variant: v }));
        fs.writeFileSync(path.join(here, `icon-${v}-small.svg`), icon({ variant: v, small: true }));
      }
      fs.writeFileSync(path.join(root, "macos/SeaBattle.icns"), icns(o.mac));
      fs.writeFileSync(path.join(root, "windows/SeaBattle.ico"), ico(o.win));
      r.end("ok");
    });
  } else if (q.url === "/art.mjs") { r.setHeader("content-type", "text/javascript"); r.setHeader("cache-control", "no-store"); r.end(fs.readFileSync(path.join(here, "art.mjs"))); }
  else { r.setHeader("content-type", "text/html"); r.end(page); }
}).listen(4817, "127.0.0.1", () => console.log("http://localhost:4817"));
