# Membuat tekstur, ikon, dan audio (butuh numpy, pillow, rsvg-convert, ffmpeg). Hasil sudah disertakan di assets/.
import numpy as np, subprocess, os, wave
from PIL import Image, ImageDraw, ImageFilter
R = np.random.default_rng(7)
T = "assets/textures/"; I = "assets/icons/"; A = "assets/audio/"

def save(arr, name, size=None):
    im = Image.fromarray(np.clip(arr, 0, 255).astype("uint8"))
    im.save(name)

def noise(n, s, octaves=3):
    out = np.zeros((n, n))
    for o in range(octaves):
        k = max(2, n // (s * 2 ** o))
        g = R.random((k, k))
        im = Image.fromarray((g * 255).astype("uint8")).resize((n, n), Image.BICUBIC)
        out += np.asarray(im) / 255.0 / (2 ** o)
    return out / out.max()

def tint(base, col, var=0.12):
    n = noise(base.shape[0], 8)
    c = np.array(col, float)
    return base[..., None] * c * (1 + (n[..., None] - 0.5) * var)

N = 512
# kayu lantai
def wood(n=512, planks=8, colors=((138, 102, 68), (126, 92, 60), (148, 110, 76), (118, 86, 56))):
    img = np.zeros((n, n, 3))
    h = n // planks
    for i in range(planks):
        col = np.array(colors[i % len(colors)], float) * R.uniform(0.9, 1.1)
        y0 = i * h
        gx = np.linspace(0, 6, n)[None, :] + R.random() * 5
        grain = np.sin(gx * 6 + noise(n, 4)[y0:y0 + h] * 8) * 0.06 + noise(n, 16)[y0:y0 + h] * 0.12
        block = col[None, None, :] * (0.92 + grain[..., None])
        img[y0:y0 + h] = block
        img[y0:y0 + 3] *= 0.55
        off = int(R.random() * n)
        img[y0:y0 + h, off:off + 3] *= 0.6
    return img
save(wood(), T + "wood_floor.png")
save(wood(256, 4, ((112, 82, 56), (104, 76, 52))), T + "wood_dark.png")
# lantai keramik
t = np.zeros((N, N, 3)) + np.array([176, 160, 138])
for i in range(0, N, N // 4):
    t[i:i + 3] *= 0.7
    t[:, i:i + 3] *= 0.7
t *= (0.95 + noise(N, 8)[..., None] * 0.1)
save(t, T + "tile_floor.png")
# dinding plester
p = np.zeros((N, N, 3)) + 235
p *= (0.96 + noise(N, 6, 4)[..., None] * 0.06)
save(p, T + "plaster.png")
# kertas UI
q = np.zeros((N, N, 3)) + np.array([246, 236, 210])
q *= (0.95 + noise(N, 3, 4)[..., None] * 0.07)
for _ in range(120):
    x, y = R.integers(0, N, 2); q[y, x:x + R.integers(2, 6)] *= 0.93
save(q, T + "paper.png")
# kain
def twill(col, n=N):
    y, x = np.mgrid[0:n, 0:n]
    d = (np.sin((x + y) * 0.9) * 0.5 + 0.5)
    base = 0.78 + d * 0.22
    return tint(base, col, 0.25)
save(twill((52, 86, 138)), T + "denim.png")
def flower(col_bg, col_f):
    img = Image.new("RGB", (N, N), col_bg)
    d = ImageDraw.Draw(img)
    for gx in range(0, N, 64):
        for gy in range(0, N, 64):
            for ox, oy in ((16, 16), (48, 48)):
                cx, cy = gx + ox, gy + oy
                for a in range(5):
                    ang = a * 1.2566
                    d.ellipse((cx + 7 * np.cos(ang) - 5, cy + 7 * np.sin(ang) - 5, cx + 7 * np.cos(ang) + 5, cy + 7 * np.sin(ang) + 5), fill=col_f)
                d.ellipse((cx - 3, cy - 3, cx + 3, cy + 3), fill=(240, 200, 70))
    a = np.asarray(img).astype(float)
    y, x = np.mgrid[0:N, 0:N]
    a *= (0.92 + (np.sin(x * 1.5) * np.sin(y * 1.5) * 0.05 + 0.04))[..., None]
    return a
save(flower((239, 230, 210), (226, 110, 140)), T + "katun.png")
y, x = np.mgrid[0:N, 0:N]
sat = (0.8 + 0.2 * np.sin(x * 0.07 + noise(N, 6) * 4) ** 2)
save(tint(sat, (176, 64, 90), 0.05), T + "satin.png")
wol = tint(0.8 + noise(N, 64, 2) * 0.2, (107, 90, 74), 0.35)
for _ in range(2500):
    xx, yy = R.integers(0, N, 2); wol[yy, xx] = np.array([190, 170, 140]) * R.uniform(0.6, 1)
save(wol, T + "wol.png")
poly = tint(0.82 + (np.sin(x * 1.4) * np.sin(y * 1.4)) * 0.1, (90, 106, 122), 0.1)
save(poly, T + "polyester.png")
lin = tint(0.8 + noise(N, 128, 1) * 0.2 + (np.sin(y * 0.5 + noise(N, 8) * 6)) * 0.05, (216, 201, 163), 0.2)
save(lin, T + "linen.png")
generic = tint(0.82 + (np.sin(x * 1.6) * np.sin(y * 1.6)) * 0.12, (201, 180, 138), 0.1)
save(generic, T + "kain.png")
# ikon (SVG putih -> PNG 96px)
ICONS = {
 "pelanggan": '<circle cx="32" cy="22" r="11"/><path d="M10 56c0-13 10-22 22-22s22 9 22 22z"/>',
 "meja": '<path d="M8 28h48v8H8z"/><path d="M12 36h6v20h-6zM46 36h6v20h-6z"/><path d="M22 10h20l4 18H18z"/>',
 "mart": '<path d="M6 12h10l6 30h28l6-22H20" fill="none" stroke="#fff" stroke-width="5" stroke-linejoin="round"/><circle cx="26" cy="52" r="5"/><circle cx="46" cy="52" r="5"/>',
 "inventaris": '<path d="M8 22l24-12 24 12v30L32 62 8 52z" opacity=".95"/><path d="M8 22l24 12 24-12M32 34v28" fill="none" stroke="#000" stroke-opacity=".35" stroke-width="3"/>',
 "pegawai": '<circle cx="22" cy="22" r="9"/><circle cx="44" cy="24" r="8"/><path d="M4 54c0-12 8-20 18-20s18 8 18 20zM36 54c0-9 4-16 12-16s12 7 12 16z"/>',
 "upgrade": '<path d="M32 4l22 24H40v22H24V28H10z"/><rect x="14" y="54" width="36" height="6" rx="3"/>',
 "pengaturan": '<circle cx="32" cy="32" r="10" fill="none" stroke="#fff" stroke-width="6"/><g stroke="#fff" stroke-width="8" stroke-linecap="round"><path d="M32 6v8M32 50v8M6 32h8M50 32h8M13 13l6 6M45 45l6 6M13 51l6-6M45 19l6-6"/></g>',
 "uang": '<circle cx="32" cy="32" r="26"/><text x="32" y="43" font-size="30" font-family="Poppins" font-weight="700" text-anchor="middle" fill="#000" fill-opacity=".45">Rp</text>',
 "jam": '<circle cx="32" cy="32" r="26" fill="none" stroke="#fff" stroke-width="6"/><path d="M32 16v17l11 7" fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round"/>',
 "bintang": '<path d="M32 4l8 17 19 3-14 13 4 19-17-10-17 10 4-19L5 24l19-3z"/>',
 "level": '<path d="M32 4l24 10v18c0 14-10 24-24 28C18 56 8 46 8 32V14z"/>',
 "pesanan": '<rect x="12" y="6" width="40" height="52" rx="6"/><path d="M20 20h24M20 30h24M20 40h14" stroke="#000" stroke-opacity=".4" stroke-width="4" stroke-linecap="round"/>',
 "listrik": '<path d="M36 2L12 36h16l-4 26 28-38H36z"/>',
 "laporan": '<rect x="8" y="34" width="12" height="24" rx="2"/><rect x="26" y="20" width="12" height="38" rx="2"/><rect x="44" y="6" width="12" height="52" rx="2"/>',
 "pause": '<rect x="14" y="10" width="12" height="44" rx="3"/><rect x="38" y="10" width="12" height="44" rx="3"/>',
 "play": '<path d="M16 8l36 24-36 24z"/>',
 "cepat": '<path d="M6 10l26 22L6 54zM32 10l26 22-26 22z"/>',
 "lambat": '<path d="M24 10v44h-8zM44 10l-20 22 20 22z"/>',
 "toko": '<path d="M6 26l6-18h40l6 18c0 6-5 10-10 10s-9-4-9-8c0 4-4 8-9 8s-9-4-9-8c0 4-4 8-9 8S6 32 6 26z"/><rect x="12" y="40" width="40" height="20" rx="2"/>',
 "tutup": '<path d="M12 12l40 40M52 12L12 52" stroke="#fff" stroke-width="9" stroke-linecap="round"/>',
 "centang": '<path d="M10 34l16 16L54 14" fill="none" stroke="#fff" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>',
 "keranjang": '<path d="M6 12h10l6 30h28l6-22H20" fill="none" stroke="#fff" stroke-width="5" stroke-linejoin="round"/><circle cx="26" cy="52" r="5"/><circle cx="46" cy="52" r="5"/>',
 "truk": '<rect x="4" y="16" width="36" height="28" rx="3"/><path d="M40 24h12l8 10v10H40z"/><circle cx="16" cy="48" r="6" stroke="#000" stroke-opacity=".4" stroke-width="3"/><circle cx="48" cy="48" r="6" stroke="#000" stroke-opacity=".4" stroke-width="3"/>',
 "gunting": '<circle cx="16" cy="48" r="9" fill="none" stroke="#fff" stroke-width="6"/><circle cx="48" cy="48" r="9" fill="none" stroke="#fff" stroke-width="6"/><path d="M20 40L50 6M44 40L14 6" stroke="#fff" stroke-width="6" stroke-linecap="round"/>',
 "jarum": '<path d="M52 6L12 56" stroke="#fff" stroke-width="5" stroke-linecap="round"/><ellipse cx="50" cy="10" rx="3.5" ry="8" transform="rotate(35 50 10)" fill="none" stroke="#fff" stroke-width="3"/>',
}
for k, v in ICONS.items():
    svg = '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64" fill="#fff">%s</svg>' % v
    open("/tmp/i.svg", "w").write(svg)
    subprocess.run(["rsvg-convert", "-w", "96", "-h", "96", "/tmp/i.svg", "-o", I + k + ".png"], check=True)
# logo
logo = '''<svg xmlns="http://www.w3.org/2000/svg" width="900" height="260" viewBox="0 0 900 260">
<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3f9ca1"/><stop offset="1" stop-color="#215b60"/></linearGradient></defs>
<rect x="20" y="30" width="860" height="190" rx="36" fill="#000" opacity=".25" transform="translate(0,8)"/>
<rect x="20" y="30" width="860" height="190" rx="36" fill="url(#g)" stroke="#f6ecd2" stroke-width="8"/>
<path d="M60 150 Q300 90 520 150 T840 130" fill="none" stroke="#f6ecd2" stroke-width="3" stroke-dasharray="14 10" opacity=".7"/>
<text x="450" y="135" font-family="Poppins" font-weight="800" font-size="104" text-anchor="middle" fill="#f6ecd2" stroke="#173f43" stroke-width="3">GASS JAHIT</text>
<rect x="230" y="158" width="440" height="42" rx="21" fill="#c0463c"/>
<text x="450" y="189" font-family="Poppins" font-weight="700" font-size="28" text-anchor="middle" fill="#fff">TAILOR SHOP SIMULATOR</text>
<circle cx="90" cy="125" r="34" fill="#f6ecd2"/><circle cx="76" cy="111" r="6" fill="#215b60"/><circle cx="104" cy="111" r="6" fill="#215b60"/><circle cx="76" cy="139" r="6" fill="#215b60"/><circle cx="104" cy="139" r="6" fill="#215b60"/><path d="M76 111L104 139M104 111L76 139" stroke="#c0463c" stroke-width="5"/>
</svg>'''
open("/tmp/logo.svg", "w").write(logo)
subprocess.run(["rsvg-convert", "-w", "900", "/tmp/logo.svg", "-o", "assets/logo.png"], check=True)

# audio
SR = 32000
def wav(name, data):
    d = np.clip(data, -1, 1)
    with wave.open("/tmp/" + name + ".wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((d * 32000).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", "/tmp/%s.wav" % name, "-c:a", "libvorbis", "-q:a", "3", A + name + ".ogg"], check=True)

def tone(f, dur, shape="sin", vol=1.0, att=0.01, rel=0.2):
    t = np.arange(int(SR * dur)) / SR
    if shape == "sin": s = np.sin(2 * np.pi * f * t)
    elif shape == "tri": s = 2 * np.abs(2 * ((f * t) % 1) - 1) - 1
    else: s = np.sin(2 * np.pi * f * t) + 0.3 * np.sin(4 * np.pi * f * t)
    env = np.minimum(1, t / att) * np.exp(-t / rel)
    return s * env * vol

def lofi(bpm=76, bars=16):
    beat = 60 / bpm
    total = int(SR * beat * 4 * bars)
    out = np.zeros(total)
    chords = [(57, [0, 3, 7, 10]), (53, [0, 4, 7, 11]), (50, [0, 3, 7, 10]), (55, [0, 4, 7, 10])]
    def mid(m): return 440 * 2 ** ((m - 69) / 12)
    for b in range(bars):
        root, iv = chords[b % 4]
        t0 = int(SR * beat * 4 * b)
        for n in iv:
            s = tone(mid(root + 12 + n), beat * 4, "tri", 0.07, 0.04, 1.6)
            out[t0:t0 + len(s)] += s[:total - t0]
        s = tone(mid(root - 12), beat * 2, "sin", 0.22, 0.01, 0.5)
        out[t0:t0 + len(s)] += s[:total - t0]
        s = tone(mid(root - 12 + 7), beat * 2, "sin", 0.15, 0.01, 0.4)
        o = t0 + int(SR * beat * 2); out[o:o + len(s)] += s[:max(0, total - o)]
        for k in range(8):
            tk = t0 + int(SR * beat * k * 0.5)
            h = (R.random(int(SR * 0.05)) * 2 - 1) * np.exp(-np.arange(int(SR * 0.05)) / (SR * 0.01)) * (0.05 if k % 2 else 0.03)
            out[tk:tk + len(h)] += h[:max(0, total - tk)]
        for k in (0, 2):
            tk = t0 + int(SR * beat * k)
            tt = np.arange(int(SR * 0.25)) / SR
            kick = np.sin(2 * np.pi * (60 * np.exp(-tt * 18) + 40) * tt) * np.exp(-tt * 9) * 0.35
            out[tk:tk + len(kick)] += kick[:max(0, total - tk)]
        scale = [0, 3, 5, 7, 10, 12, 15]
        for k in range(4):
            if R.random() < 0.75:
                m = root + 24 + scale[R.integers(0, len(scale))]
                s = tone(mid(m), beat, "sin", 0.08, 0.005, 0.35)
                o = t0 + int(SR * beat * (k + R.choice([0, 0.5])))
                out[o:o + len(s)] += s[:max(0, total - o)]
    out = np.convolve(out, np.ones(6) / 6, mode="same")
    return out / np.abs(out).max() * 0.6
wav("musik", lofi())
def machine_loop():
    n = int(SR * 0.5); t = np.arange(n) / SR
    s = np.sin(2 * np.pi * 95 * t) * 0.3 + (R.random(n) * 2 - 1) * 0.25
    s *= (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 14 * t))) * 0.8
    s = np.convolve(s, np.ones(4) / 4, mode="same")
    return s * 0.7
wav("mesin_loop", machine_loop())
def snip():
    n = int(SR * 0.16); t = np.arange(n) / SR
    s = (R.random(n) * 2 - 1) * np.exp(-t * 40) + np.sin(2 * np.pi * 2800 * t) * np.exp(-t * 60) * 0.5
    return s * 0.6
wav("gunting", snip())
def cash():
    a = tone(1318, 0.12, "sin", 0.5, 0.002, 0.05); b = tone(1760, 0.5, "sin", 0.5, 0.002, 0.18)
    return np.concatenate([a, b])
wav("kasir", cash())
def door():
    a = tone(784, 0.25, "sin", 0.5, 0.002, 0.12); b = tone(1047, 0.45, "sin", 0.5, 0.002, 0.2)
    return np.concatenate([a, b])
wav("pintu", door())
def notif():
    return np.concatenate([tone(880, 0.1, "sin", 0.5, 0.002, 0.05), tone(1175, 0.3, "sin", 0.5, 0.002, 0.12)])
wav("notif", notif())
def pop():
    return tone(520, 0.12, "sin", 0.6, 0.002, 0.04) + tone(780, 0.12, "sin", 0.3, 0.002, 0.03)
wav("klik", pop())
def boom():
    n = int(SR * 0.5); t = np.arange(n) / SR
    return (np.sin(2 * np.pi * (140 * np.exp(-t * 4) + 50) * t) * np.exp(-t * 6) + (R.random(n) * 2 - 1) * np.exp(-t * 30) * 0.4) * 0.8
wav("kirim", boom())
print("ok")
