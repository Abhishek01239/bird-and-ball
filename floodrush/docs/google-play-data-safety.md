# Data safety form: prepared answers

For version 2.5.0. Based on the finished build and on Google's own list for the ads SDK ([GMA Next-Gen SDK, data disclosure](https://developers.google.com/admob/android/next-gen/privacy/play-data-disclosure)). You are responsible for the answers you submit. Check them again whenever an SDK, an ad network or a feature changes.

## Overview questions

| Question | Prepared answer | Why |
|---|---|---|
| Does your app collect or share any of the required user data types? | Yes | The ads SDK does |
| Is all of the user data encrypted in transit? | Yes | Google states that the SDK uses TLS. The game itself sends nothing |
| Do you provide a way for users to request that their data is deleted? | No, unless you decide to handle such requests by email | The game deletes its own local data, but that was never collected in Play's sense. Google holds the ads data |
| Account creation | No accounts | There is no login in the game |

## Data types

| Data category | Type | Collected? | Shared? | Purpose | SDK or system | Declaration in Play Console | Evidence |
|---|---|---|---|---|---|---|---|
| Location | Approximate location | Yes | Yes | Advertising or marketing; Analytics; Fraud prevention, security and compliance | Google ads SDK, from the IP address | Collected and shared, not ephemeral, required | Google's disclosure page. No location permission in the build, and coarse location is switched off in `FrostAds.java` |
| Location | Precise location | No | No | | None | Do not tick | No location permission in the build |
| App activity | App interactions | Yes | Yes | same three | Google ads SDK | Collected and shared, required | Google's disclosure page |
| App info and performance | Crash logs | Yes | Yes | same three | Google ads SDK | Collected and shared, required | Google's disclosure page. The game turns SDK crash reporting off, but Google's list does not say that this removes the data type, so it is declared |
| App info and performance | Diagnostics | Yes | Yes | same three | Google ads SDK | Collected and shared, required | Google's disclosure page |
| Device or other IDs | Device or other IDs | Yes | Yes | same three | Google ads SDK (advertising ID, app set ID) | Collected and shared, required | Google's disclosure page; `AD_ID` permission in the build |
| App activity | Game progress, ducks, goals, settings | No | No | | Game, `scripts/save_system.gd` | Do not tick: it never leaves the device | The game's scripts contain no network code |
| Personal info | Age group (only if the audience is "mixed") | No | No | | Game, `scripts/ads.gd` | Do not tick for the year of birth, which is not kept. **Confirm:** the game passes a child or teen flag to Google's SDK, not the age | `set_year()` in `scripts/ads.gd` |
| Personal info, Financial info, Health, Messages, Photos, Audio, Files, Calendar, Contacts, Web browsing | all | No | No | | None | Do not tick | No such permission or code |

"Required" means that players cannot switch the collection off inside the game. In regions with a consent form they can refuse, but not everywhere, so the stricter answer is the safe one.

## To confirm before you submit

1. Google's disclosure page still says the same for the SDK version in `docs/third-party-sdk-audit.md`.
2. You have not added mediation or other ad networks in AdMob. Each one needs its own entries.
3. If your final audience is children only, the `AD_ID` permission is removed from the build automatically. Check with Google's page which identifiers still apply.
4. The answers match `docs/privacy-policy.md`.
