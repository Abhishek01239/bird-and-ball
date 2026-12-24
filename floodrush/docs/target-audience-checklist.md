# Target audience: your decision

Google asks for the age groups your game is made for. The answer changes which ads are legal. **Chosen by the owner on 24 December 2026: children and older players**, `mode="mixed"` in `release.cfg`. Declare the same groups in Play Console.

**Open before release:** Google's [list of approved ads SDKs](https://support.google.com/googleplay/android-developer/answer/12955712) says that an app whose audience includes children and that shows ads must use a version on the list. The SDK in this game is not on it (checked 24 December 2026); `com.google.android.gms:play-services-ads` 19.0.0 or later is. The game shows no ads to children, but the wording is about the app, so do not rely on that. Move to the listed SDK, or get confirmation from Google that this one is approved, before uploading.

## What to weigh

Google makes its own assessment from the look of the game and the store listing, and can remove a game whose declared audience does not match. Flood Rush has cartoon animals, rubber ducks and bright rings, which appeal to children. It also has dragons, boss chases and a realistic look that suit teenagers and adults. Declaring only "13 and over" may be questioned. Do not choose an older group just to get better-paying ads.

| Your honest answer | `mode` | Play Console age groups | What the game does |
|---|---|---|---|
| Made for children | `children` | Under 13 only | Child-directed ad requests, G-rated, rewarded ads only, no advertising ID permission |
| Made for children and older players | `mixed` | Under 13 and older groups | Asks once for the year of birth, in neutral words, before any ads software starts. Children are treated as above, teenagers get teen treatment |
| Made for teenagers and adults | `teens` | 13 and over | Ads rated up to `max_ad_rating`, consent form where required |
| Made for adults | `adults` | 18 and over | The same |

If you are unsure, `mixed` is the cautious choice for this game.

## If children are included

- [x] **The ads SDK is approved for children.** The game uses `com.google.android.gms:play-services-ads` 25.5.0. On 24 December 2026 Google's [list](https://support.google.com/googleplay/android-developer/answer/12955712) named 19.0.0 or later, and the [Google Play SDK Index](https://play.google.com/sdks/details/com-google-android-gms-play-services-ads) showed the SDK in the Families Ads SDK Program and listed 25.5.0 without a warning.
- [ ] **Check that again shortly before you upload**, and whenever the SDK version changes. If the version is no longer fine, set `families_sdk_verified=false` in `release.cfg`; children then see no ads.
- [ ] Ads shown to children must be possible to close after 5 seconds, rewarded ads included. Check this on a phone.
- [ ] Meet all of the [Families policies](https://support.google.com/googleplay/android-developer/answer/9893335), and the laws on children's data in the countries where you publish, such as COPPA and GDPR. Get legal advice if you are unsure.
- [ ] Have the privacy policy say how children's information is handled. The prepared text does.

## If children are not included

- [ ] Keep the icon, screenshots and description free of anything aimed at children.
- [ ] In some European countries the age of consent for data use is up to 16. In Google's consent message, use the option for the age you need, or choose `mixed`.
- [ ] Complete "Appeal to children" in Play Console truthfully.

## After deciding

1. Set `mode` in `release.cfg`.
2. Choose the same groups under Play Console > Policy and programs > App content > Target audience and content.
3. Build again. The choice is part of the build.
