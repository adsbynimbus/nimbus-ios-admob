//
//  AdRenderType+AdMob.swift
//  Nimbus
//  Created on 2/24/25
//  Copyright © 2025 Nimbus Advertising Solutions Inc. All rights reserved.
//

import NimbusKit
import GoogleMobileAds

extension AdController.AdRenderType {
    /// - Parameter adaptiveSize: An adaptive `AdSize` (e.g. from
    ///   `currentOrientationInlineAdaptiveBanner(width:)`). When set for a banner it is
    ///   used as-is (not rebuilt from a CGSize, which would drop the SDK's reserved
    ///   `flags`) and takes precedence over `bannerSize`.
    func adMobSignalRequest(
        adUnitId: String,
        adaptiveSize: GoogleMobileAds.AdSize?,
        bannerSize: CGSize? = nil,
        nativeAdOptions: AdMobNativeAdOptions? = nil
    ) throws -> SignalRequest {
        let signalRequest = try signalFromAdType(
            adaptiveSize: adaptiveSize,
            bannerSize: bannerSize,
            nativeAdOptions: nativeAdOptions
        )
        signalRequest.adUnitID = adUnitId
        signalRequest.requestAgent = "nimbus"
        
        let extras = Extras()
        extras.additionalParameters = ["query_info_type": "requester_type_2"]
        signalRequest.register(extras)
        return signalRequest
    }

    private func signalFromAdType(
        adaptiveSize: GoogleMobileAds.AdSize? = nil,
        bannerSize: CGSize? = nil,
        nativeAdOptions: AdMobNativeAdOptions? = nil
    ) throws -> SignalRequest {
        switch self {
        case .banner:
            let signalRequest = BannerSignalRequest(signalType: "requester_type_2")
            if let adaptiveSize {
                signalRequest.adSize = adaptiveSize
            } else if let bannerSize {
                signalRequest.adSize = adSizeFor(cgSize: bannerSize)
            } else {
                throw NimbusError.admob(reason: .invalidState, stage: .request, detail: "Ad size is missing")
            }
            return signalRequest
        case .native:
            guard let nativeAdOptions else {
                throw NimbusError.admob(reason: .configuration, stage: .request, detail: "Native ad options are missing")
            }
            
            let signal = NativeSignalRequest(signalType: "requester_type_2")
            signal.isImageLoadingDisabled = nativeAdOptions.disableImageLoading
            signal.shouldRequestMultipleImages = nativeAdOptions.shouldRequestMultipleImages
            signal.mediaAspectRatio = nativeAdOptions.mediaAspectRatio
            signal.preferredAdChoicesPosition = nativeAdOptions.preferredAdChoicesPosition
            signal.isCustomMuteThisAdRequested = nativeAdOptions.customMuteThisAdRequested
            return signal
        case .interstitial:
            return InterstitialSignalRequest(signalType: "requester_type_2")
        case .rewarded:
            return RewardedSignalRequest(signalType: "requester_type_2")
        @unknown default:
            throw NimbusError.admob(reason: .unsupported, stage: .request, detail: rawValue)
        }
    }
}
