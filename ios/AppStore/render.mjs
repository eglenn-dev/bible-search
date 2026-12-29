#!/usr/bin/env node
// Adds captions to the raw screenshots from capture.sh and writes them at
// the exact sizes App Store Connect accepts, as JPEG (no alpha allowed).
// Usage: node render.mjs [device ...]
import { execFile } from "node:child_process";
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import path from "node:path";
import { promisify } from "node:util";

const run = promisify(execFile);
const here = import.meta.dirname;
const chrome = process.env.CHROME ?? "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";

const SHOTS = [
    ["results", "Search scripture<br>by meaning"],
    ["passage", "Read any verse<br>in its context"],
    ["ask", "Ask a question,<br>check the sources"],
    ["saved", "Keep the passages<br>that matter to you"],
    ["reference", "Start from a verse,<br>find what relates to it"],
    ["filters", "Narrow it by source,<br>speaker or year"],
    ["dark", "Easy on the eyes<br>at night"],
];

// radius: the display's corners, as a share of the canvas width.
const DEVICES = {
    "iphone-medium": { w: 1206, h: 2622, radius: 0.12 },
    "iphone-large": { w: 1320, h: 2868, radius: 0.12 },
    "ipad-13": { w: 2752, h: 2064, radius: 0.012 },
    "duo-inner": { w: 2853, h: 2007, radius: 0.03 },
    "duo-outer": { w: 1398, h: 2034, radius: 0.06 },
};

function page({ w, h, radius }, caption, image, dark) {
    const wide = w > h;
    const text = wide ? caption.replace("<br>", " ") : caption;
    const size = wide ? h * 0.043 : Math.min(w * 0.082, h * 0.05);
    const shot = wide ? 0.82 : 0.8;
    return `<!doctype html><meta charset="utf-8"><style>
*{margin:0;box-sizing:border-box}
body{width:${w}px;height:${h}px;overflow:hidden;display:flex;flex-direction:column;align-items:center;
  background:${dark ? "linear-gradient(#1f2a30,#0f1416)" : "linear-gradient(#fff,#dff3fa)"}}
h1{flex:1;display:flex;align-items:center;text-align:center;color:${dark ? "#fff" : "#10333f"};
  font:600 ${size}px/1.16 ui-serif,"New York",Georgia,serif;letter-spacing:-.01em}
.d{flex:none;margin-bottom:${h * 0.035}px;padding:${w * 0.007}px;border-radius:${w * (radius * shot + 0.007)}px;
  background:${dark ? "#3a464c" : "#10333f"};box-shadow:0 ${h * 0.008}px ${h * 0.03}px rgba(16,60,78,.22)}
img{display:block;width:${w * shot}px;height:${h * shot}px;border-radius:${w * radius * shot}px}
</style><h1><span>${text}</span></h1><div class="d"><img src="data:image/png;base64,${image}"></div>`;
}

const temp = mkdtempSync(path.join(tmpdir(), "gh-store-"));
const jobs = [];
for (const [key, device] of Object.entries(DEVICES)) {
    if (process.argv.length > 2 && !process.argv.includes(key)) continue;
    const raw = path.join(here, "../build", `raw-${key}`);
    if (!existsSync(raw)) continue;
    const out = path.join(here, "screenshots", key);
    rmSync(out, { recursive: true, force: true });
    mkdirSync(out, { recursive: true });
    for (const [i, [name, caption]] of SHOTS.entries()) {
        const file = path.join(raw, `${name}.png`);
        if (!existsSync(file)) {
            console.warn(`missing: ${key}/${name}`);
            continue;
        }
        const id = `${String(i + 1).padStart(2, "0")}-${name}`;
        jobs.push(async () => {
            // Landscape captures are stored sideways with a rotation tag,
            // which the browser applies: either way up has the right shape.
            const png = readFileSync(file);
            const [iw, ih] = [png.readUInt32BE(16), png.readUInt32BE(20)];
            const long = Math.max(iw, ih) / Math.min(iw, ih);
            if (Math.abs(long - Math.max(device.w, device.h) / Math.min(device.w, device.h)) > 0.01) throw new Error(`${key}/${name} is ${iw}x${ih}`);
            const base = path.join(temp, `${key}-${id}`);
            writeFileSync(`${base}.html`, page(device, caption, png.toString("base64"), name === "dark"));
            await run(chrome, ["--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                `--user-data-dir=${base}-profile`, `--window-size=${device.w},${device.h}`,
                `--screenshot=${base}.png`, `file://${base}.html`]);
            const jpg = path.join(out, `${id}.jpg`);
            await run("sips", ["-s", "format", "jpeg", "-s", "formatOptions", "90", `${base}.png`, "--out", jpg]);
            const { stdout } = await run("sips", ["-g", "pixelWidth", "-g", "pixelHeight", jpg]);
            const [w, h] = [...stdout.matchAll(/: (\d+)/g)].map((m) => Number(m[1]));
            if (w !== device.w || h !== device.h) throw new Error(`${jpg} came out ${w}x${h}`);
            console.log(`${key}/${id}.jpg ${w}x${h}`);
        });
    }
}
// Two at a time: each one starts a browser.
await Promise.all([0, 1].map(async () => { while (jobs.length) await jobs.shift()(); }));
rmSync(temp, { recursive: true, force: true });
