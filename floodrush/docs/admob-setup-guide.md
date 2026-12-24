# AdMob setup

The game is ready for your AdMob account but contains no real IDs. None were made up.

## What ads there are

| Ad | When | Reward |
|---|---|---|
| Rewarded | Player taps "WATCH AD, RIDE ON" after a crash | Second chance, once per run |
| Rewarded | Player taps "Watch an ad: +N ducks" on the results | The ducks of that run once more |
| Rewarded | Player taps "Watch an ad: +100 ducks" in Daily goals | 100 ducks, 5 times a day |
| Interstitial | After a finished run, announced, before the results | None |

There are no banners: the portrait screen has no place that would not be tapped by accident. There are no ads at launch, during a ride, on pause or on leaving.

Interstitial limits, at the top of `scripts/ads.gd`: none in a player's first 3 runs, at most every 3rd run, at least 3 minutes after any other ad, not in the first 2 minutes, not after a ride under 20 seconds, not over a new best distance, at most 5 per session and 12 per day, never for children.

## Steps

1. Create an account at [admob.google.com](https://admob.google.com/) and finish the payment and identity details.
2. Apps > Add app > Android. The app is not on a store yet; you can link it after publishing.
3. Add two ad units: one **Rewarded** (reward amount 1, item "reward"; the game decides what the player gets) and one **Interstitial**.
4. Open `release.cfg` and enter the app ID (with `~`) and the two unit IDs (with `/`).
5. Privacy & messaging: create and publish the **European regulations** message and the **US states** message for this app, with your privacy policy address. Without a published message Google's form cannot appear, and no ads are requested in those regions.
6. Blocking controls: choose the ad categories you do not want beside your game. Set the maximum ad content rating to match `max_ad_rating`.
7. After publishing, link the Play Store page in AdMob and put the `app-ads.txt` line AdMob gives you on the website named in your store listing.

## Testing without risk

- Builds from the "Android APK" preset, and all debug builds, always use Google's public test ads, whatever is in `release.cfg`. Every test ad is labelled "Test Ad".
- Store builds refuse Google's test IDs.
- Never tap ads in your own published game, and never ask others to. Google treats it as invalid traffic and can close the account. If you must run a store build yourself, first register your phone as a test device in AdMob > Settings.
- To see the consent form in a test build, set `geography=1` under `[test]` in `release.cfg` and enter your phone's hashed ID, which Android's log prints on the first start. A form only appears for an app ID with a published message, so with Google's sample app ID it may not be shown.

## What to look at on a phone before release

Each of these has been tested with a stand-in, not with Google's servers:

1. All three rewarded ads: finish one, close one early, lose the connection during one.
2. An interstitial after the fourth run, and the results after it.
3. Sound stops during an ad and returns after it.
4. The consent form at the first start, and "Change ad privacy choices" afterwards.
5. Airplane mode from the start: no ad buttons, everything else works.
