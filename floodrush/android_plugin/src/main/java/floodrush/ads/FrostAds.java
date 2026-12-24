package floodrush.ads;

import android.app.Activity;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.os.SystemClock;
import android.util.Log;

import androidx.annotation.NonNull;

import com.google.android.libraries.ads.mobile.sdk.MobileAds;
import com.google.android.libraries.ads.mobile.sdk.common.AdLoadCallback;
import com.google.android.libraries.ads.mobile.sdk.common.AdRequest;
import com.google.android.libraries.ads.mobile.sdk.common.AgeRestrictedTreatment;
import com.google.android.libraries.ads.mobile.sdk.common.FullScreenContentError;
import com.google.android.libraries.ads.mobile.sdk.common.LoadAdError;
import com.google.android.libraries.ads.mobile.sdk.common.RequestConfiguration;
import com.google.android.libraries.ads.mobile.sdk.initialization.InitializationConfig;
import com.google.android.libraries.ads.mobile.sdk.interstitial.InterstitialAd;
import com.google.android.libraries.ads.mobile.sdk.interstitial.InterstitialAdEventCallback;
import com.google.android.libraries.ads.mobile.sdk.rewarded.RewardedAd;
import com.google.android.libraries.ads.mobile.sdk.rewarded.RewardedAdEventCallback;
import com.google.android.ump.ConsentDebugSettings;
import com.google.android.ump.ConsentForm;
import com.google.android.ump.ConsentInformation;
import com.google.android.ump.ConsentRequestParameters;
import com.google.android.ump.UserMessagingPlatform;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.Set;

/**
 * Thin bridge: Google's consent SDK (UMP) and the GMA Next-Gen ads SDK. It holds no rules of its own except one:
 * nothing is initialised or requested before UMP says that ads may be requested. When and how often is decided in scripts/ads.gd.
 */
public class FrostAds extends GodotPlugin {
	private static final String TAG = "FrostAds";
	private static final String REWARDED = "rewarded";
	private static final String INTERSTITIAL = "interstitial";
	private static final long FRESH_MS = 55 * 60 * 1000L; // a loaded ad may not be shown after an hour

	private volatile ConsentInformation consent;
	private volatile ConsentForm form;
	private volatile boolean starting;
	private volatile boolean started;
	private volatile RewardedAd rewarded;
	private volatile InterstitialAd interstitial;
	private volatile long rewardedAt;
	private volatile long interstitialAt;

	public FrostAds(Godot godot) {
		super(godot);
	}

	@NonNull
	@Override
	public String getPluginName() {
		return TAG;
	}

	@NonNull
	@Override
	public Set<SignalInfo> getPluginSignals() {
		return Set.of(
				new SignalInfo("consent_updated", String.class), // error text, empty when fine
				new SignalInfo("form_ready"),
				new SignalInfo("form_closed", String.class),
				new SignalInfo("started", String.class),
				new SignalInfo("loaded", String.class),
				new SignalInfo("load_failed", String.class, String.class),
				new SignalInfo("opened", String.class),
				new SignalInfo("closed", String.class),
				new SignalInfo("show_failed", String.class, String.class),
				new SignalInfo("earned"));
	}

	// ---- consent

	/** To be called at every launch. geography: 0 real, 1 EEA, 3 regulated US state, 4 other; only honoured on test devices. */
	@UsedByGodot
	public void gather(boolean underAge, int geography, String testDevice) {
		runOnHostThread(() -> {
			Activity a = getActivity();
			if (a == null) {
				return;
			}
			try {
				ConsentRequestParameters.Builder p = new ConsentRequestParameters.Builder().setTagForUnderAgeOfConsent(underAge);
				if (geography > 0) {
					ConsentDebugSettings.Builder d = new ConsentDebugSettings.Builder(a).setDebugGeography(geography);
					if (!testDevice.isEmpty()) {
						d.addTestDeviceHashedId(testDevice);
					}
					p.setConsentDebugSettings(d.build());
				}
				consent = UserMessagingPlatform.getConsentInformation(a);
				consent.requestConsentInfoUpdate(a, p.build(), () -> {
					emitSignal("consent_updated", "");
					if (consentRequired() && consent.isConsentFormAvailable()) {
						loadForm();
					}
				}, e -> emitSignal("consent_updated", e.getErrorCode() + " " + e.getMessage()));
			} catch (RuntimeException e) {
				Log.w(TAG, "consent", e);
				emitSignal("consent_updated", String.valueOf(e));
			}
		});
	}

	private void loadForm() {
		Activity a = getActivity();
		if (a == null) {
			return;
		}
		UserMessagingPlatform.loadConsentForm(a, f -> {
			form = f;
			emitSignal("form_ready");
		}, e -> emitSignal("form_closed", e.getErrorCode() + " " + e.getMessage()));
	}

	@UsedByGodot
	public boolean consentRequired() {
		return consent != null && consent.getConsentStatus() == ConsentInformation.ConsentStatus.REQUIRED;
	}

	/** Google's own form, shown when the game says the moment is right. */
	@UsedByGodot
	public boolean showForm() {
		ConsentForm f = form;
		if (f == null) {
			return false;
		}
		form = null;
		runOnHostThread(() -> {
			Activity a = getActivity();
			if (a == null) {
				emitSignal("form_closed", "no activity");
				return;
			}
			f.show(a, e -> {
				emitSignal("form_closed", e == null ? "" : e.getErrorCode() + " " + e.getMessage());
				if (e == null && consentRequired()) {
					loadForm();
				}
			});
		});
		return true;
	}

	@UsedByGodot
	public boolean canRequest() {
		return consent != null && consent.canRequestAds();
	}

	@UsedByGodot
	public boolean privacyRequired() {
		return consent != null && consent.getPrivacyOptionsRequirementStatus() == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED;
	}

	@UsedByGodot
	public void showPrivacy() {
		runOnHostThread(() -> {
			Activity a = getActivity();
			if (a == null) {
				emitSignal("form_closed", "no activity");
				return;
			}
			UserMessagingPlatform.showPrivacyOptionsForm(a, e -> {
				rewarded = null; // fetched under the old choice
				interstitial = null;
				emitSignal("form_closed", e == null ? "" : e.getErrorCode() + " " + e.getMessage());
			});
		});
	}

	// ---- ads

	/** age: "child", "teen" or "" ; rating: G, PG, T or MA */
	@UsedByGodot
	public void start(String age, String rating) {
		if (starting || started || !canRequest()) {
			return;
		}
		Activity a = getActivity();
		if (a == null) {
			return;
		}
		starting = true;
		new Thread(() -> {
			try {
				ApplicationInfo info = a.getPackageManager().getApplicationInfo(a.getPackageName(), PackageManager.GET_META_DATA);
				String id = info.metaData.getString("com.google.android.gms.ads.APPLICATION_ID");
				if (id == null || id.isEmpty()) {
					throw new IllegalStateException("no AdMob application id in the manifest");
				}
				MobileAds.initialize(a.getApplicationContext(), new InitializationConfig.Builder(id).setRequestConfiguration(config(age, rating)).disableSdkCrashReporting().build());
				started = true;
				emitSignal("started", "");
			} catch (Exception e) {
				Log.w(TAG, "start", e);
				emitSignal("started", String.valueOf(e));
			}
			starting = false;
		}, "ads-start").start();
	}

	private static RequestConfiguration config(String age, String rating) {
		RequestConfiguration.MaxAdContentRating r = switch (rating) {
			case "MA" -> RequestConfiguration.MaxAdContentRating.MAX_AD_CONTENT_RATING_MA;
			case "T" -> RequestConfiguration.MaxAdContentRating.MAX_AD_CONTENT_RATING_T;
			case "PG" -> RequestConfiguration.MaxAdContentRating.MAX_AD_CONTENT_RATING_PG;
			default -> RequestConfiguration.MaxAdContentRating.MAX_AD_CONTENT_RATING_G;
		};
		return new RequestConfiguration.Builder()
				.setMaxAdContentRating("child".equals(age) ? RequestConfiguration.MaxAdContentRating.MAX_AD_CONTENT_RATING_G : r)
				.setAgeRestrictedTreatment("child".equals(age) ? AgeRestrictedTreatment.CHILD : "teen".equals(age) ? AgeRestrictedTreatment.TEEN : AgeRestrictedTreatment.UNSPECIFIED)
				.setCoarseLocationCollectionEnabled(false)
				.build();
	}

	@UsedByGodot
	public void load(String kind, String unit) {
		if (!started || !canRequest()) {
			emitSignal("load_failed", kind, "not allowed yet");
			return;
		}
		AdRequest q = new AdRequest.Builder(unit).build();
		if (kind.equals(REWARDED)) {
			RewardedAd.load(q, new AdLoadCallback<RewardedAd>() {
				@Override
				public void onAdLoaded(@NonNull RewardedAd ad) {
					rewarded = ad;
					rewardedAt = SystemClock.elapsedRealtime();
					emitSignal("loaded", REWARDED);
				}

				@Override
				public void onAdFailedToLoad(@NonNull LoadAdError e) {
					emitSignal("load_failed", REWARDED, e.toString());
				}
			});
		} else {
			InterstitialAd.load(q, new AdLoadCallback<InterstitialAd>() {
				@Override
				public void onAdLoaded(@NonNull InterstitialAd ad) {
					interstitial = ad;
					interstitialAt = SystemClock.elapsedRealtime();
					emitSignal("loaded", INTERSTITIAL);
				}

				@Override
				public void onAdFailedToLoad(@NonNull LoadAdError e) {
					emitSignal("load_failed", INTERSTITIAL, e.toString());
				}
			});
		}
	}

	@UsedByGodot
	public void mute(boolean on) {
		if (started) {
			MobileAds.setUserMutedApp(on);
		}
	}

	@UsedByGodot
	public boolean isReady(String kind) {
		boolean r = kind.equals(REWARDED);
		return (r ? rewarded != null : interstitial != null) && canRequest()
				&& SystemClock.elapsedRealtime() - (r ? rewardedAt : interstitialAt) < FRESH_MS;
	}

	@UsedByGodot
	public void show(String kind) {
		runOnHostThread(() -> {
			Activity a = getActivity();
			boolean r = kind.equals(REWARDED);
			if (a == null || a.isFinishing() || !isReady(kind)) {
				emitSignal("show_failed", kind, "nothing to show");
				return;
			}
			if (r) {
				RewardedAd ad = rewarded;
				rewarded = null;
				ad.setAdEventCallback(new RewardedAdEventCallback() {
					@Override
					public void onAdMetadataChanged() {
					}

					@Override
					public void onAdShowedFullScreenContent() {
						emitSignal("opened", REWARDED);
					}

					@Override
					public void onAdDismissedFullScreenContent() {
						emitSignal("closed", REWARDED);
					}

					@Override
					public void onAdFailedToShowFullScreenContent(@NonNull FullScreenContentError e) {
						emitSignal("show_failed", REWARDED, e.toString());
					}
				});
				ad.show(a, item -> emitSignal("earned"));
			} else {
				InterstitialAd ad = interstitial;
				interstitial = null;
				ad.setAdEventCallback(new InterstitialAdEventCallback() {
					@Override
					public void onAdShowedFullScreenContent() {
						emitSignal("opened", INTERSTITIAL);
					}

					@Override
					public void onAdDismissedFullScreenContent() {
						emitSignal("closed", INTERSTITIAL);
					}

					@Override
					public void onAdFailedToShowFullScreenContent(@NonNull FullScreenContentError e) {
						emitSignal("show_failed", INTERSTITIAL, e.toString());
					}
				});
				ad.show(a);
			}
		});
	}
}
