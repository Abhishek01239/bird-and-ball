# 🕊️ bird-and-ball 🎮

Small games I made for fun: two Python/Pygame classics, plus three original mobile games that ship as Android APKs.

---

## 📱 Android games (APK)

| Game | How to play |
|------|-------------|
| **Gravity Flip** | Tap to flip gravity between the floor and the ceiling. Dodge the spiked blocks. It gets faster the longer you survive. |
| **Chroma Lanes** | Your orb has a color. Tap left/right (or swipe) to switch between 3 lanes, and pass only through the gate that matches your orb. The orb changes color after every gate. |
| **Orbit Hop** | You orbit a planet. Tap to launch off in a straight line and get caught by the next planet's orbit. Miss and you're lost in space. Later planets move. |

**Download:** grab the APKs from the [latest release](../../releases/latest) (`gravity-flip.apk`, `chroma-lanes.apk`, `orbit-hop.apk`).
Install on Android 8.0+ and allow *Install unknown apps* for your browser or file manager.

**Play in a browser:** open `games/<game>/index.html`. It works with mouse, keyboard (Space / arrow keys) or touch.

### How the APKs are built
- Each game is a single self-contained HTML5 canvas file in `games/`.
- `android/` is a tiny WebView wrapper. It has one Gradle product flavor per game, so each game gets its own app name, icon and package id.
- `.github/workflows/build-apks.yml` builds all three APKs on every push to `main` and attaches them to the `games-latest` release.

---

## 🐍 Python games (Pygame)

1. **Flappy Bird Clone** 🐦: tap/press to flap the bird through pipes.
2. **Dodge Ball** 🏐: move your player and dodge falling balls.

```bash
pip install pygame
python flappy_bird.py
python dodge_ball.py
```

---

## 📂 Project structure

```
games/            HTML5 games (one folder each)
android/          Android WebView wrapper (Gradle, one flavor per game)
.github/workflows APK build + release
flappy_bird.py    Pygame
dodge_ball.py     Pygame
```

---

## 💰 Ads (AdMob)
The Android builds show a banner and an interstitial (every 3rd game over) using Google AdMob. The IDs in `MainActivity.java` and `AndroidManifest.xml` are Google's **test** IDs. Replace them with your AdMob IDs before a real release.
