// Dessin de l'icône. Repère : tuile de 824 x 824.
// variant : "mac" (marge + ombre), "win" (pleine surface). small : version simplifiée (<= 32 px).
const S = 824, C = S / 2;

// Rectangle à coins continus, proche de la grille Apple (rayon ~186).
function squircle() {
  const r = 205, k = 46, e = S - r;
  return `M${r} 0H${e}C${S - k - 22} 0 ${S} ${k + 22} ${S} ${r}V${e}C${S} ${S - k - 22} ${S - k - 22} ${S} ${e} ${S}H${r}C${k + 22} ${S} 0 ${S - k - 22} 0 ${e}V${r}C0 ${k + 22} ${k + 22} 0 ${r} 0Z`;
}

const defs = `
<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#0b2447"/><stop offset=".45" stop-color="#14507a"/><stop offset=".75" stop-color="#2b8a9e"/></linearGradient>
<linearGradient id="sun" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#ffb13d"/><stop offset=".55" stop-color="#ff6a3a"/><stop offset="1" stop-color="#e8363c"/></linearGradient>
<radialGradient id="glow"><stop offset=".5" stop-color="#ff8a4a" stop-opacity=".55"/><stop offset="1" stop-color="#ff8a4a" stop-opacity="0"/></radialGradient>
<linearGradient id="hl" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#f4f8fb"/><stop offset="1" stop-color="#b4c6d4"/></linearGradient>
<linearGradient id="hr" x1="1" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#7f98ad"/><stop offset="1" stop-color="#4b657d"/></linearGradient>
<linearGradient id="sea1" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1c7a94"/><stop offset="1" stop-color="#0d3f63"/></linearGradient>
<linearGradient id="sea2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#14567c"/><stop offset="1" stop-color="#08233f"/></linearGradient>
<linearGradient id="rim" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".45"/><stop offset=".3" stop-color="#fff" stop-opacity=".05"/><stop offset="1" stop-color="#fff" stop-opacity=".08"/></linearGradient>
<clipPath id="tile"><path d="${squircle()}"/></clipPath>
<clipPath id="right"><rect x="${C}" y="0" width="${C}" height="${S}"/></clipPath>
<filter id="drop" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="12" stdDeviation="14" flood-color="#000" flood-opacity=".35"/></filter>`;

const mirror = s => s + `<g transform="matrix(-1 0 0 1 ${S} 0)">${s}</g>`;

function reticle(small) {
  const y = 340;
  let s = `<circle cx="${C}" cy="${y}" r="360" fill="url(#glow)"/><circle cx="${C}" cy="${y}" r="${small ? 285 : 226}" fill="url(#sun)"/>`;
  if (small) return s;
  s += `<g fill="none" stroke="#ffe3bd" stroke-width="13" stroke-linecap="round"><circle cx="${C}" cy="${y}" r="275"/>`;
  s += `<path d="M${C - 305} ${y}H${C - 245}M${C + 305} ${y}H${C + 245}"/></g>`;
  return s;
}

// Superstructure : formes claires, puis la moitié droite est ombrée.
function tower(small) {
  const shape = small
    ? `<path d="M386 110H438V215H490V320H530V480H294V320H334V215H386Z"/>`
    : `<rect x="405" y="104" width="14" height="110" rx="7"/><rect x="352" y="140" width="120" height="13" rx="6.5"/>
       <path d="M374 192H450L458 262H366Z"/><path d="M318 252H506L492 344H332Z"/><path d="M276 336H548L562 480H262Z"/>`;
  let s = `<g fill="#dbe6ee">${shape}</g><g fill="#8ba3b6" clip-path="url(#right)">${shape}</g>`;
  if (!small) s += `<path d="M338 278H486L482 306H342Z" fill="#12304c"/>
    <path d="M350 284H374V300H352ZM386 284H407V300H386ZM417 284H438V300H417ZM450 284H474L472 300H450Z" fill="#ffd35c"/>
    <rect x="384" y="214" width="56" height="14" rx="4" fill="#12304c"/>`;
  return s;
}

function sideGuns(small) {
  const w = small ? 38 : 20;
  const one = small
    ? `<path d="M280 395L150 300" stroke="#24435f" stroke-width="${w}" stroke-linecap="round"/>`
    : `<g stroke="#24435f" stroke-width="${w}" stroke-linecap="round"><path d="M262 392L158 318"/><path d="M250 420L140 352"/></g>
       <path d="M214 440L232 380Q240 362 262 362H312V450H214Z" fill="#3a5a76"/>`;
  return mirror(one);
}

function turret(small) {
  if (small) return "";
  const muzzle = x => `<circle cx="${x}" cy="392" r="23" fill="#c9d7e2"/><circle cx="${x}" cy="392" r="13" fill="#0c2138"/>`;
  return `<path d="M316 450L332 366Q335 352 350 352H474Q489 352 492 366L508 450Z" fill="#4d6a84"/>
    <path d="M335 362Q339 352 350 352H474Q485 352 489 362Z" fill="#7d97ac"/>${[356, 412, 468].map(muzzle).join("")}`;
}

function hull(small) {
  const left = small ? `M412 440H160C190 570 290 650 320 760H412Z` : `M412 424Q310 432 196 470C226 580 306 650 330 760H412Z`;
  let s = `<path d="${left}" fill="url(#hl)"/><g transform="matrix(-1 0 0 1 ${S} 0)"><path d="${left}" fill="url(#hr)"/></g>`;
  if (small) s += `<path d="M156 418H668L654 474H170Z" fill="#12304c"/>`;
  if (!small) s += `<path d="M196 470Q310 432 412 424Q514 432 628 470L623 488Q512 450 412 443Q312 450 201 488Z" fill="#12304c" opacity=".55"/>` +
    mirror(`<path d="M318 520V566M300 548Q302 572 318 574Q334 572 336 548M307 530H329" fill="none" stroke="#1d3a55" stroke-width="9" stroke-linecap="round"/>`);
  return s;
}

function sea(small) {
  const back = `<path d="M0 575Q68 540 137 575T274 575T411 575T548 575T685 575T824 575V824H0Z" fill="url(#sea1)"/>`;
  const foam = mirror(`<path d="M412 610C396 668 340 700 262 690C210 684 176 700 150 730C230 722 330 760 412 742Z" fill="#fff"/>` +
    (small ? "" : `<path d="M412 672C380 716 320 728 262 716C330 742 380 748 412 740Z" fill="#a9dbe6"/>`));
  const front = `<path d="M-71 712Q-2 672 67 712T205 712T343 712T481 712T619 712T757 712T895 712V824H-71Z" fill="url(#sea2)"/>` +
    (small ? "" : `<path d="M-71 712Q-2 672 67 712T205 712T343 712T481 712T619 712T757 712T895 712" fill="none" stroke="#5cc0d2" stroke-width="9" opacity=".8"/>
      <path d="M110 776Q145 758 180 776T250 776M714 776Q679 758 644 776T574 776M352 778Q382 796 412 784Q442 796 472 778" fill="none" stroke="#3d93b0" stroke-width="9" stroke-linecap="round" opacity=".7"/>`);
  return { back, foam, front };
}

export function icon({ variant = "mac", small = false, size = 1024 } = {}) {
  const w = sea(small), grid = [];
  if (!small) for (let i = 1; i < 8; i++) grid.push(`M${i * 103} 0V600M0 ${i * 103}H824`);
  const ship = sideGuns(small) + tower(small) + turret(small) + hull(small) + w.foam;
  const art = `<g clip-path="url(#tile)"><rect width="824" height="824" fill="url(#sky)"/>
    <path d="${grid.join("")}" stroke="#bfe9ff" stroke-width="3" opacity=".13"/>
    ${reticle(small)}${w.back}${ship}${w.front}</g>` +
    (small ? "" : `<path d="${squircle()}" fill="none" stroke="url(#rim)" stroke-width="5" transform="translate(2.5 2.5) scale(.99393)"/>`);
  const pose = variant === "mac"
    ? (small ? `translate(62 62) scale(${900 / S})` : `translate(100 100)`)
    : `scale(${1024 / S})`;
  const shadow = variant === "mac" && !small ? `<path d="${squircle()}" fill="#0b2447" filter="url(#drop)"/>` : "";
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${size}" height="${size}" viewBox="0 0 1024 1024"><defs>${defs}</defs><g transform="${pose}">${shadow}${art}</g></svg>`;
}
