package com.joshking15.neonrush.testads;

import android.app.Activity;
import android.os.SystemClock;
import com.google.android.gms.ads.AdError;
import com.google.android.gms.ads.AdRequest;
import com.google.android.gms.ads.FullScreenContentCallback;
import com.google.android.gms.ads.LoadAdError;
import com.google.android.gms.ads.MobileAds;
import com.google.android.gms.ads.rewarded.RewardedAd;
import com.google.android.gms.ads.rewarded.RewardedAdLoadCallback;
import com.google.android.ump.ConsentInformation;
import com.google.android.ump.ConsentRequestParameters;
import com.google.android.ump.UserMessagingPlatform;
import java.util.concurrent.atomic.AtomicReference;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/** Google demo ads only. All SDK calls and per-show state live on Android's UI thread. */
public final class NeonRewardedTest extends GodotPlugin {
    private static final String PACKAGE = "com.joshking15.neonrush.testads";
    private static final String DEMO_REWARDED = "ca-app-pub-3940256099942544/5224354917";

    private static final int[] NO_COMPLETION = new int[0];
    private static final long DEMO_MAX_AGE_MS = 55 * 60 * 1000L;
    private final AtomicReference<int[]> completion = new AtomicReference<>();
    private volatile boolean ready;
    private volatile long adExpiresAt;
    // 0: enable/retry, 1: checking, 2: privacy form available.
    private volatile int privacyStatus;
    private ConsentInformation consent;
    private RewardedAd nextAd;
    private int loadGeneration;
    private int activeRequest;
    private boolean earned;
    private boolean loading;
    private boolean initializing;
    private boolean initialized;
    private boolean consentApproved;

    public NeonRewardedTest(Godot godot) {
        super(godot);
    }

    @Override public String getPluginName() {
        return "NeonRewardedTest";
    }

    private boolean canUse(Activity host) {
        return host != null && PACKAGE.equals(host.getPackageName()) &&
            (host.getApplicationInfo().flags & android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE) != 0;
    }

    @UsedByGodot public boolean isRewardReady() {
        return ready && SystemClock.elapsedRealtime() < adExpiresAt;
    }

    @UsedByGodot public int getPrivacyStatus() {
        return privacyStatus;
    }

    @UsedByGodot public int[] takeCompletion() {
        int[] result = completion.getAndSet(null);
        return result == null ? NO_COMPLETION : result;
    }

    @UsedByGodot public void openTestAdsOptions() {
        Activity host = getActivity();
        if (canUse(host)) host.runOnUiThread(() -> requestConsent(host));
    }

    private void requestConsent(Activity host) {
        if (privacyStatus == 1 || activeRequest != 0 || host.isFinishing()) return;
        boolean showPrivacyOptions = privacyStatus == 2;
        privacyStatus = 1;
        consentApproved = false;
        ready = false;
        nextAd = null;
        loading = false;
        loadGeneration++;
        consent = UserMessagingPlatform.getConsentInformation(host);
        if (showPrivacyOptions) {
            UserMessagingPlatform.showPrivacyOptionsForm(host,
                error -> finishConsent(host, error == null));
        } else {
            consent.requestConsentInfoUpdate(host, new ConsentRequestParameters.Builder().build(),
                () -> UserMessagingPlatform.loadAndShowConsentFormIfRequired(host,
                    error -> finishConsent(host, error == null)),
                error -> finishConsent(host, false));
        }
    }

    private void finishConsent(Activity host, boolean successful) {
        privacyStatus = consent.getPrivacyOptionsRequirementStatus()
            == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED ? 2 : 0;
        consentApproved = successful && consent.canRequestAds();
        if (!mayRequest(host)) return; // fail closed, even with cached consent
        if (initialized) {
            preload(host);
        } else if (!initializing) {
            initializing = true;
            MobileAds.initialize(host, status -> host.runOnUiThread(() -> {
                initialized = true;
                initializing = false;
                preload(host);
            }));
        }
    }

    private boolean mayRequest(Activity host) {
        return canUse(host) && !host.isFinishing() && privacyStatus != 1
            && consentApproved && consent != null && consent.canRequestAds();
    }

    private void preload(Activity host) {
        if (!initialized || !mayRequest(host) || loading || nextAd != null || activeRequest != 0) return;
        loading = true;
        int generation = ++loadGeneration;
        RewardedAd.load(host, DEMO_REWARDED, new AdRequest.Builder().build(), new RewardedAdLoadCallback() {
            @Override public void onAdLoaded(RewardedAd ad) {
                if (generation != loadGeneration) return;
                loading = false;
                if (!mayRequest(host)) return;
                nextAd = ad;
                adExpiresAt = SystemClock.elapsedRealtime() + DEMO_MAX_AGE_MS;
                ready = true;
            }
            @Override public void onAdFailedToLoad(LoadAdError error) {
                if (generation != loadGeneration) return;
                loading = false;
                ready = false;
                // A missing ad never blocks the game and is not retried in a loop.
            }
        });
    }

    @UsedByGodot public boolean showReward(int requestId) {
        Activity host = getActivity();
        if (requestId <= 0 || !canUse(host) || !isRewardReady()) return false;
        ready = false;
        host.runOnUiThread(() -> showOnUi(host, requestId));
        return true;
    }

    private void showOnUi(Activity host, int requestId) {
        if (!mayRequest(host) || nextAd == null || activeRequest != 0) {
            completion.set(new int[] {requestId, 0});
            return;
        }
        RewardedAd ad = nextAd;
        nextAd = null;
        activeRequest = requestId;
        earned = false;
        ad.setFullScreenContentCallback(new FullScreenContentCallback() {
            @Override public void onAdDismissedFullScreenContent() {
                complete(host, requestId, true);
            }
            @Override public void onAdFailedToShowFullScreenContent(AdError error) {
                complete(host, requestId, false);
            }
        });
        try {
            ad.show(host, reward -> {
                if (activeRequest == requestId) earned = true;
            });
        } catch (RuntimeException showError) {
            complete(host, requestId, false);
        }
    }

    private void complete(Activity host, int requestId, boolean dismissed) {
        if (activeRequest != requestId) return;
        completion.set(new int[] {requestId, dismissed && earned ? 1 : 0});
        activeRequest = 0;
        earned = false;
        preload(host);
    }
}
