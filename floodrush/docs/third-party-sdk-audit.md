# SDK, permission and data audit

For version 2.6.1. Read from the finished Android build and from the resolved list of libraries, not from memory.

## Before and after

| | 2.3.1 | 2.4.0 |
|---|---|---|
| Engine | Godot 4.4.1 | Godot 4.7.2 |
| Target Android version | 14 (APK), 15 (AAB) | 16, API 36 (both) |
| Lowest Android version | 5 (APK), 7 (AAB) | 7, API 24 (both) |
| 16 KB memory pages | No | Yes |
| Network code | None | Google's ads and consent SDKs only |
| Third-party SDKs | None | Google Mobile Ads, User Messaging Platform |
| Analytics, crash reporting, accounts, purchases | None | None |
| Home-screen launcher role | Registered by mistake in the APK | Removed |

## SDKs added

| SDK | Version | Why | Data |
|---|---|---|---|
| `com.google.android.gms:play-services-ads` | 25.5.0 | Rewarded ads and interstitials. The Google ads SDK that is in Google Play's Families Ads SDK Program. The newer Next-Gen SDK, used up to 2.6.0, was not in it on 24 December 2026 | IP address, approximate location from it, interactions, diagnostics, advertising ID, app set ID. Collected and shared for advertising, analytics and fraud prevention |
| `com.google.android.ump:user-messaging-platform` | 4.0.0 | Google's official consent form | Consent status, and what is needed to decide whether a form is required |

They bring about 60 supporting libraries, mostly AndroidX, Kotlin and Google Play services. None is a separate tracking product.

One supporting library was raised above the version Google asks for, because of a published weakness: Guava 33.7.2 (CVE-2026-102554). After that, a lookup of all 63 libraries in the OSV database on 24 December 2026 found none. Running on a phone is still to be confirmed.

## Settings that reduce data

- Nothing is initialised or requested before the consent SDK allows it.
- The part of the ads SDK that starts by itself at launch (`MobileAdsInitProvider`) is removed. It only checks the app ID, and it would crash a build that has none.
- Permissions for interest topics, ad attribution and the Privacy Sandbox advertising ID are removed.
- Location, phone state and storage permissions are explicitly removed, so a later SDK version cannot add them unnoticed.
- For children only, the advertising ID permission is removed as well.

## Permissions in the build

| Permission | From | Needed? |
|---|---|---|
| INTERNET, ACCESS_NETWORK_STATE | Ads | Yes, for ads. The game itself works offline |
| VIBRATE | Game | Yes, can be switched off in settings |
| `com.google.android.gms.permission.AD_ID` | Ads | Yes for ads to adults and teenagers |
| WAKE_LOCK, FOREGROUND_SERVICE | WorkManager, used by the ads SDK | Kept: removing them can break the SDK. No prompt |

None of them makes Android ask the player anything. There is no access to contacts, SMS, call logs, microphone, camera, location or files.

## Components other apps can reach

The launcher entry; WorkManager's job service and diagnostics receiver, and the profile installer, which are protected by system permissions. Everything else is closed. Unencrypted traffic is blocked by Android's default for this target version. Backup is off.

## Data the game stores

`profile.json` and its backup copy in the app's private storage. Players can delete them under Privacy.

## Repeat this audit

After any SDK or engine update: build the AAB, run `python3 tools/check_release.py build/FrostlineFloodRush.aab`, compare the permissions with this table, and read Google's data disclosure page again.
