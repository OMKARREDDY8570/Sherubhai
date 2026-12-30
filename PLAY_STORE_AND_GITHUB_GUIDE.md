# Sheru Bhai: The Billionaire Rush — Cloud Android Build & Play Store Guide

Zero local Android Studio or heavy laptop required! GitHub Actions compiles the real Android `.apk` and `.aab` in the cloud using **Godot 4.3 (`gl_compatibility`, ARM64, 60 FPS)**.

## 1. Push This Project to GitHub
Click the **GitHub** button in AI Studio to push this repo to your connected GitHub account.

## 2. Download Your Installable Android APK
1. Open your repo on GitHub → click the **Actions** tab.
2. Click **Build Android APK & Play Store AAB** (it runs automatically on push to `main`, or click **Run workflow**).
3. Wait ~3–4 minutes for the green checkmark.
4. Scroll down to **Artifacts** → download **`sheru-bhai-android-builds.zip`**.
5. Unzip → transfer **`sheru-bhai-rush.apk`** to your Android phone → tap to install!

## 3. Upgrade Graphics with Real Rigged 3D `.glb` Models (No Code Edits Needed!)
Drop any mobile-optimized `.glb` models directly into `godot_project/assets/models/`:
- `sheru_bhai.glb` (rigged white lion in white suit & shades)
- `sheru_gtr.glb`, `imperial_suv.glb`, `bombay_roadster.glb`, `royal_superbike.glb`, `maharaja_v12.glb`

Push to GitHub → GitHub Actions automatically packs them into your new APK.

## 4. Google Play Store Signed `.aab` Release (Optional)
To generate a signed **Google Play App Bundle (`.aab`)**, add 3 secrets under **GitHub Repo → Settings → Secrets and variables → Actions**:
1. `ANDROID_KEYSTORE_BASE64` — base64 output of your upload `.keystore` file (`base64 -w 0 release.keystore`)
2. `ANDROID_KEYSTORE_ALIAS` — your keystore key alias
3. `ANDROID_KEYSTORE_PASSWORD` — your keystore password

Then re-run the workflow and download `sheru-bhai-rush.aab` to upload straight to **Google Play Console**.

## Included Play Store Art Assets
- **App Icon (`1:1`)**: `godot_project/assets/icon.jpg`
- **Feature Graphic (`16:9`)**: `godot_project/assets/feature_graphic.jpg`
- **Title Key Art (`16:9`)**: `godot_project/assets/title_backdrop.jpg`
- **Seamless PBR Textures**: `godot_project/assets/textures/` (`asphalt_road.jpg`, `jaipur_sandstone.jpg`, `goa_sand.jpg`)
