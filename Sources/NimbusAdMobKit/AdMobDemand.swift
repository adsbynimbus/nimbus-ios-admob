//
//  AdMobDemand.swift
//  Nimbus
//  Created on 8/28/25
//  Copyright © 2025 Nimbus Advertising Solutions Inc. All rights reserved.
//

import NimbusKit
import Foundation

/// Adds AdMob bidding to a Nimbus request.
///
/// Call from within a demand block:
/// ```swift
/// let bannerAd = Nimbus.bannerAd(position: "position") {
///     demand {
///         admob(bannerAdUnitId: "<adUnitId>")
///     }
/// }
/// ```
/// - Parameter bannerAdUnitId: The AdMob banner ad unit ID.
/// - Returns: A demand component representing AdMob bidding.
public func admob(bannerAdUnitId: String) -> DemandComponent {
    AdMob(adRenderType: .banner, adUnitId: bannerAdUnitId)
}

/// Adds AdMob bidding for an adaptive banner to a Nimbus request.
///
/// Call from within a demand block:
/// ```swift
/// let bannerAd = Nimbus.bannerAd(position: "position") {
///     demand {
///         admobAdaptive(bannerAdUnitId: "<adUnitId>")
///     }
/// }
/// ```
///
/// The adaptive size type depends on the Nimbus ad unit:
/// - A Dynamic Unit (`Nimbus.dynamicUnit`) bids for an inline adaptive banner. Google
///   picks the height at serve time, up to the device's height in the current
///   orientation, so the container must be able to grow once the ad has loaded.
/// - Any other banner bids for a large anchored adaptive banner, whose height is
///   derived from the width.
///
/// If `width` is omitted, the width of the app's key window (minus its safe-area
/// insets) is used. It is read again on every request, including refreshes, so it
/// follows rotation and window resizing. This is right for full-width banners; for a
/// banner inside a narrower container, pass that container's width instead, read
/// after layout (for example in `viewDidLayoutSubviews`), not in `viewDidLoad`.
///
/// If no usable width is available (a width of 0 or less, or no window yet), the
/// request falls back to its fixed banner size.
/// - Parameters:
///   - bannerAdUnitId: The AdMob banner ad unit ID.
///   - width: Optional width in points the banner will be laid out at. Defaults to
///     the key window's safe-area width, resolved on each request.
/// - Returns: A demand component representing AdMob bidding.
public func admobAdaptive(
    bannerAdUnitId: String,
    width: CGFloat? = nil
) -> DemandComponent {
    AdMob(
        adRenderType: .banner,
        adUnitId: bannerAdUnitId,
        nativeAdOptions: nil,
        adaptiveWidth: .init(width: width)
    )
}

/// Adds AdMob bidding to a Nimbus request.
///
/// Call from within a demand block:
/// ```swift
/// let bannerAd = Nimbus.nativeAd(position: "position") {
///     demand {
///         admob(nativeAdUnitId: "<adUnitId>", options: AdMobNativeAdOptions())
///     }
/// }
/// ```
/// - Parameters:
///   - nativeAdUnitId: The AdMob native ad unit ID.
///   - options: Native ad options
/// - Returns: A demand component representing AdMob bidding.
public func admob(nativeAdUnitId: String, options: AdMobNativeAdOptions) -> DemandComponent {
    AdMob(adRenderType: .native, adUnitId: nativeAdUnitId, nativeAdOptions: options)
}

/// Adds AdMob bidding to a Nimbus request.
///
/// Call from within a demand block:
/// ```swift
/// let bannerAd = Nimbus.interstitialAd(position: "position") {
///     demand {
///         admob(interstitialAdUnitId: "<adUnitId>")
///     }
/// }
/// ```
/// - Parameter interstitialAdUnitId: The AdMob interstitial ad unit ID.
/// - Returns: A demand component representing AdMob bidding.
public func admob(interstitialAdUnitId: String) -> DemandComponent {
    AdMob(adRenderType: .interstitial, adUnitId: interstitialAdUnitId)
}

/// Adds AdMob bidding to a Nimbus request.
///
/// Call from within a demand block:
/// ```swift
/// let bannerAd = Nimbus.rewardedAd(position: "position") {
///     demand {
///         admob(rewardedAdUnitId: "<adUnitId>")
///     }
/// }
/// ```
/// - Parameter rewardedAdUnitId: The AdMob banner ad unit ID.
/// - Returns: A demand component representing AdMob bidding.
public func admob(rewardedAdUnitId: String) -> DemandComponent {
    AdMob(adRenderType: .rewarded, adUnitId: rewardedAdUnitId)
}

private struct AdMob: DemandComponent {
    let adRenderType: AdController.AdRenderType
    let adUnitId: String
    let nativeAdOptions: AdMobNativeAdOptions?
    let adaptiveWidth: AdaptiveWidth?
    
    init(
        adRenderType: AdController.AdRenderType,
        adUnitId: String,
        nativeAdOptions: AdMobNativeAdOptions? = nil,
        adaptiveWidth: AdaptiveWidth? = nil
    ) {
        self.adRenderType = adRenderType
        self.adUnitId = adUnitId
        self.nativeAdOptions = nativeAdOptions
        self.adaptiveWidth = adaptiveWidth
    }
    
    func apply(to adRequest: AdRequest) -> AdRequest {
        var modified = adRequest
        modified.append(interceptor: AdMobRequestInterceptor(
            adUnitId: adUnitId,
            adRenderType: adRenderType,
            nativeAdOptions: nativeAdOptions,
            adaptiveWidth: adaptiveWidth
        ))
        
        return modified
    }
}
