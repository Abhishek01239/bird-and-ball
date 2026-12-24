# Release checklist for Google Play

State of 2.6.1: the game builds, but it is **not ready to upload**. The open boxes need you. Google decides on approval; nothing here guarantees it. Menu names in Play Console change now and then.

## 1. Decide and enter

- [ ] Confirm the package name `com.abhishek.games.frostline.floodrush`. It is public and can never change after the first upload.
- [x] Decide the target audience: children and older players (`mixed`)
- [x] Use an ads SDK that Google has approved for apps with children in the audience: `docs/target-audience-checklist.md`
- [ ] AdMob account and IDs in `release.cfg`: `docs/admob-setup-guide.md`
- [ ] Fill in the four placeholders in `docs/privacy-policy.md`, then run `python3 tools/make_policy_html.py`. Have the text checked if you are unsure about your legal duties.
- [ ] Put `docs/privacy-policy.html` on a public https address without login (your website, GitHub Pages, Google Sites). Enter the address in `release.cfg` as `policy_url`.

## 2. Signing key

Create it once, on your own computer. Keep the file and its password in two safe places and out of the repository.

```bash
keytool -genkeypair -v -keystore upload-key.jks -alias upload -keyalg RSA -keysize 4096 -validity 10000
```

## 3. Build

Needs Godot 4.7.2 with export templates, JDK 17 and Android SDK platform 36 with build tools 36.1.0. In the editor: Project > Install Android Build Template, once.

```bash
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/to/upload-key.jks
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=upload
read -rs GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD && export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
godot --headless --path . --export-release "Android AAB" build/FrostlineFloodRush.aab
python3 tools/check_release.py build/FrostlineFloodRush.aab
```

- [ ] The last command ends with "nothing missing here".
- [ ] For every later upload raise `version/code` in both presets.

## 4. Play Console

- [ ] Developer account paid and identity verified.
- [ ] Create app: name, language, **Game**, **Free**. A free game cannot be made paid later.
- [ ] Accept Play App Signing at the first upload.
- [ ] App content:
  - [ ] Privacy policy: your https address
  - [ ] Ads: **Yes, my app contains ads**
  - [ ] App access: all functionality is available without special access
  - [ ] Content rating: fill in the questionnaire. Mention cartoon creatures attacking the player; no blood, no gambling, no chat, no purchases
  - [ ] Target audience: as decided in step 1
  - [ ] Data safety: `docs/google-play-data-safety.md`
  - [ ] Advertising ID: Yes; Advertising or marketing, Analytics, Fraud prevention (No, if the game is for children only)
  - [ ] Government app, financial features, health, news: No
- [ ] Store listing: short and full description, 512 x 512 icon, 1024 x 500 feature graphic, phone screenshots from the game, contact email, website.

## 5. Test

- [ ] Internal testing: upload the AAB, install it from the Play link and go through the list at the end of `docs/admob-setup-guide.md`. Register your phone as an AdMob test device first.
- [ ] Read the pre-launch report and fix crashes.
- [ ] Try a low-end phone, a tablet and Android 16.
- [ ] Personal accounts created after 13 November 2023: a closed test with at least 12 testers who stay in for 14 days without a break, then apply for production access.

What has been tried on Android so far, on 24 December 2026, in an Android 11 emulator without a graphics card:

- The full game installs and its engine starts without a crash. No picture could be seen there.
- A small test app with the same ads code asks Google for consent, starts the ads SDK (play-services-ads 25.5.0) and sends ad requests, and Google answers with test ads. With no network it carries on without ads.
- No real test ad or consent form has been seen yet: the emulator's web component is from 2020 and too old for them. This has to be checked on a phone.

## 6. Publish

- [ ] Choose countries, start with a staged rollout, watch crashes and reviews.
- [ ] Link the store page in AdMob and publish `app-ads.txt`.

## Requirements this build meets

| Requirement | State |
|---|---|
| Target API 36, required for new apps and updates since 31 August 2026 | Yes |
| 64-bit libraries | Yes |
| 16 KB memory pages | Yes, 0x4000 aligned |
| App bundle, not debuggable, no unencrypted traffic | Yes |
| Only expected permissions | Yes |
