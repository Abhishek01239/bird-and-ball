package com.abhishek.games;

import android.app.Activity;
import android.graphics.Color;
import android.os.Bundle;
import android.view.View;
import android.view.ViewGroup;
import android.view.WindowManager;
import android.webkit.JavascriptInterface;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.widget.LinearLayout;

import com.google.android.gms.ads.AdRequest;
import com.google.android.gms.ads.AdSize;
import com.google.android.gms.ads.AdView;
import com.google.android.gms.ads.LoadAdError;
import com.google.android.gms.ads.MobileAds;
import com.google.android.gms.ads.interstitial.InterstitialAd;
import com.google.android.gms.ads.interstitial.InterstitialAdLoadCallback;

/** Shows the bundled HTML5 game full screen, with a banner and an interstitial from AdMob. */
public class MainActivity extends Activity {
    // Google's public TEST ad unit IDs. Replace with your own AdMob IDs before a real release.
    static final String BANNER_ID = "ca-app-pub-3940256099942544/6300978111";
    static final String INTERSTITIAL_ID = "ca-app-pub-3940256099942544/1033173712";
    // Show a full-screen ad after every Nth game over, so players are not interrupted each time.
    static final int GAMES_PER_AD = 3;

    private WebView web;
    private AdView banner;
    private InterstitialAd interstitial;
    private int gameOvers = 0;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        MobileAds.initialize(this, status -> { });

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(Color.BLACK);

        web = new WebView(this);
        web.setBackgroundColor(Color.BLACK);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true); // keeps best scores
        s.setMediaPlaybackRequiresUserGesture(false);
        web.addJavascriptInterface(new Bridge(), "Android");
        web.loadUrl("file:///android_asset/index.html");
        root.addView(web, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));

        banner = new AdView(this);
        banner.setAdUnitId(BANNER_ID);
        banner.setAdSize(AdSize.BANNER);
        root.addView(banner, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        setContentView(root);
        hideSystemBars(root);
        banner.loadAd(new AdRequest.Builder().build());
        loadInterstitial();
    }

    private void loadInterstitial() {
        InterstitialAd.load(this, INTERSTITIAL_ID, new AdRequest.Builder().build(),
                new InterstitialAdLoadCallback() {
                    @Override public void onAdLoaded(InterstitialAd ad) { interstitial = ad; }
                    @Override public void onAdFailedToLoad(LoadAdError error) { interstitial = null; }
                });
    }

    /** Called from the game's JavaScript when a round ends: Android.onGameOver(). */
    class Bridge {
        @JavascriptInterface
        public void onGameOver() {
            runOnUiThread(() -> {
                gameOvers++;
                if (gameOvers % GAMES_PER_AD == 0 && interstitial != null) {
                    interstitial.show(MainActivity.this);
                    interstitial = null;
                    loadInterstitial();
                }
            });
        }
    }

    private void hideSystemBars(View v) {
        v.setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                | View.SYSTEM_UI_FLAG_FULLSCREEN
                | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
                | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN);
    }

    @Override
    public void onWindowFocusChanged(boolean hasFocus) {
        super.onWindowFocusChanged(hasFocus);
        if (hasFocus) hideSystemBars(getWindow().getDecorView());
    }

    @Override
    protected void onPause() { super.onPause(); web.onPause(); banner.pause(); }

    @Override
    protected void onResume() { super.onResume(); web.onResume(); banner.resume(); }

    @Override
    protected void onDestroy() { banner.destroy(); web.destroy(); super.onDestroy(); }
}
