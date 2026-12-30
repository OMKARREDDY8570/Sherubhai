# Free Asset Upload Guide — Sheru Bhai: The Billionaire Rush

Yes! Dropping real 3D `.glb` models and real `.mp3`/`.ogg`/`.wav` audio files into the folders below **automatically replaces** the built-in placeholder shapes and synth music the next time GitHub Actions builds your APK. No code edits needed.

---

## 1. Where to Find Free Assets (100% Legal for Games)

### 3D Character (Sheru Bhai Lion in a Suit)
- **Meshy.ai** or **Tripo3D.ai** (Free tier): Generate a stylized cartoon lion wearing a white suit & sunglasses from a text prompt, then export as **`.glb`**.
- **Mixamo.com** (Free with Adobe account): Auto-rig your character and add a running animation before exporting (optional — export as `.glb` via Blender).
- **Sketchfab.com**: Filter by **Downloadable + Free + CC0/CC-BY**, search `"stylized lion"`, `"cartoon runner"`, or `"animal suit"`. Download the **glTF / GLB** format.

### 3D Supercars, SUVs, Bikes & Traffic
- **Kenney.nl** (`kenney.nl/assets/car-kit` & `city-kit-roads`): Free CC0 low-poly glossy `.glb` cars, taxis, and buses — runs at a locked 60 FPS on Android.
- **Quaternius.com** (Free CC0): Stylized vehicle packs and city packs with clean `.glb` exports.
- **Sketchfab.com**: Search `"low poly supercar"`, `"low poly g wagon"`, `"low poly superbike"`, `"indian city bus"`, or `"mumbai taxi"`. Pick **GLB / glTF** format.

### Hype BGM Music (Free Royalty-Free)
- **Pixabay.com/music**: Search `"indian trap beat"`, `"arcade hype"`, `"phonk bass"`, or `"bollywood electronic"`. Download **`.mp3`** (or convert to **`.ogg`** for smaller APK size & seamless looping).
- **OpenGameArt.org**: Search `"racing synthwave loop"` or `"runner background music"`.

### Punchy Sound Effects (Free)
- **Freesound.org** or **Pixabay.com/sound-effects**: Search for coin chime, button pop, whoosh jump, slide, turbo boost, car crash crunch, bump stumble, and fanfare victory. Download **`.wav`** or **`.ogg`**.

---

## 2. Exact Folders & Filenames

Upload **only** the exact filenames listed below. Any file you skip will safely fall back to the built-in 3D model or sound.

### 3D Models → `godot_project/assets/models/`
| Exact Filename | Replaces | Target Triangle Budget |
|---|---|---|
| `sheru_bhai.glb` | Main lion runner character | Under 12,000 tris |
| `sheru_gtr.glb` | Starter sports coupe | Under 18,000 tris |
| `imperial_suv.glb` | Luxury G-Wagon SUV | Under 18,000 tris |
| `bombay_roadster.glb` | Convertible roadster | Under 18,000 tris |
| `royal_superbike.glb` | Superbike | Under 16,000 tris |
| `maharaja_v12.glb` | Hypercar | Under 20,000 tris |
| `bus_city.glb` | Mumbai BEST city bus obstacle | Under 10,000 tris |
| `traffic_taxi.glb` | Kaali-Peeli taxi traffic | Under 8,000 tris |
| `traffic_car.glb` | Regular traffic cars | Under 8,000 tris |

**Model Checklist (for 60 FPS Android):**
- Format: **`.glb`** (single self-contained file with textures packed inside)
- Facing direction: front facing **`-Z`** (Godot forward)
- Pivot point: bottom-center on the ground (`Y = 0`)
- Textures: **512×512** or **1024×1024** max

### Audio & Hype BGM → `godot_project/assets/audio/`
Supports **`.ogg`**, **`.mp3`**, or **`.wav`** (keep the base filename exact — `.ogg` is checked first, then `.mp3`, then `.wav`):

| Exact Filename | Plays When | Recommended Length |
|---|---|---|
| `bgm_menu.ogg` (or `.mp3`) | Home Screen lobby hype beat | 60–120s loop |
| `bgm_rush.ogg` (or `.mp3`) | Active running & driving hype beat | 60–150s loop |
| `sfx_click.wav` (or `.ogg`/`.mp3`) | Any button tap | 0.05–0.15s |
| `sfx_coin.wav` | Coin pickup | 0.1–0.25s |
| `sfx_jump.wav` | Runner jump | 0.15–0.3s |
| `sfx_slide.wav` | Runner slide under gate | 0.2–0.35s |
| `sfx_powerup.wav` | Power-up pickup / suit equip / car enter | 0.3–0.6s |
| `sfx_boost.wav` | Speed boost pad | 0.3–0.6s |
| `sfx_stumble.wav` | Side-swipe lane graze | 0.2–0.4s |
| `sfx_crash.wav` | Head-on collision crash | 0.4–0.8s |
| `sfx_victory.wav` | Race win / challenge win | 0.8–2.0s |

---

## 3. How to Upload on GitHub (No Download Needed!)

You do **not** need to download the entire project to add assets:

1. Open your repository on **github.com** in your browser (phone or PC).
2. To upload **3D models**:
   - Navigate into `godot_project` → `assets` → `models`.
   - Click **Add file** → **Upload files**.
   - Drag/select your renamed `.glb` files (e.g., `sheru_bhai.glb`, `sheru_gtr.glb`, `bus_city.glb`).
   - Scroll down and click **Commit changes**.
3. To upload **music & SFX**:
   - Navigate into `godot_project` → `assets`.
   - If the `audio` folder does not exist yet: click **Add file** → **Create new file**, type `audio/README.txt`, type `audio folder` inside, and click **Commit changes**.
   - Open `godot_project/assets/audio/`, click **Add file** → **Upload files**, select your renamed `.mp3`/`.ogg`/`.wav` files, and click **Commit changes**.
4. Wait ~2–4 minutes for **Actions → Build Android APK** to turn green automatically.
5. Open the completed run, download **`sheru-bhai-rush.apk`**, install it, and your real 3D models & hype music load automatically!
