//
//  AdMobRequestInterceptor.swift
//  NimbusAdMobKit
//  Created on 9/3/24
//  Copyright © 2024 Nimbus Advertising Solutions Inc. All rights reserved.
//

import NimbusKit
import GoogleMobileAds
import UIKit

final class AdMobRequestInterceptor {
    let adUnitId: String
    let adRenderType: AdController.AdRenderType
    let nativeAdOptions: AdMobNativeAdOptions?
    let adaptiveWidth: AdaptiveWidth?
    private let bridge: AdMobRequestBridgeType
    
    init(
        adUnitId: String,
        adRenderType: AdController.AdRenderType,
        nativeAdOptions: AdMobNativeAdOptions? = nil,
        adaptiveWidth: AdaptiveWidth? = nil,
        bridge: AdMobRequestBridgeType = AdMobRequestBridge()
    ) {
        self.adUnitId = adUnitId
        self.adRenderType = adRenderType
        self.nativeAdOptions = nativeAdOptions
        self.adaptiveWidth = adaptiveWidth
        self.bridge = bridge
    }
}

extension AdMobRequestInterceptor: NimbusRequest.Interceptor {
    func modifyRequest(request: NimbusRequest) async throws -> [NimbusRequest.Delta] {
        // Resolved per request so refreshes pick up rotation and window size changes.
        // Dynamic Units bid for an inline adaptive banner, other banners for an anchored one.
        // Reading the window and currentOrientationInlineAdaptiveBanner(width:) both
        // require the main actor, so the whole size is resolved there.
        var adaptiveSize: GoogleMobileAds.AdSize?
        if adRenderType == .banner, let adaptiveWidth {
            let isDynamicUnit = request.adUnitType == .dynamic
            adaptiveSize = await MainActor.run {
                guard let width = adaptiveWidth.width, width > 0 else { return nil }
                return isDynamicUnit
                    ? currentOrientationInlineAdaptiveBanner(width: width)
                    : largeAnchoredAdaptiveBanner(width: width)
            }
        }

        let signalRequest = try adRenderType.adMobSignalRequest(
            adUnitId: adUnitId,
            adaptiveSize: adaptiveSize,
            bannerSize: request.bannerSize,
            nativeAdOptions: nativeAdOptions
        )
        let signal = try await bridge.generateSignal(request: signalRequest)
        
        try Task.checkCancellation()
        return [.init(target: .user, key: "admob_gde_signals", value: signal)]
    }
}
