//
//  AdMobRequestInterceptorTests.swift
//  NimbusAdMobKitTests
//  Created on 9/12/24
//  Copyright © 2024 Nimbus Advertising Solutions Inc. All rights reserved.
//

@testable import NimbusAdMobKit
@testable import NimbusKit
import NimbusKit
import GoogleMobileAds
import Testing

@Suite("AdMob interceptor tests")
struct AdMobInterceptorAsyncTests {
    @Test func signalDoesntGetAttachedWhenSignalFailed() async {
        let interceptor = AdMobRequestInterceptor(
            adUnitId: "adUnit",
            adRenderType: .interstitial,
            bridge: MockRequestBridge { _ in throw SignalError() }
        )

        await #expect(throws: SignalError.self) {
            let info = try await NimbusRequest(from: Nimbus.bannerAd(position: "pos", size: .banner).adRequest!.request)
            _ = try await interceptor.modifyRequest(request: info)
        }
    }

    @Test func signalGetsAttachedToRequest() async throws {
        let interceptor = AdMobRequestInterceptor(
            adUnitId: "adUnit",
            adRenderType: .banner,
            bridge: MockRequestBridge { _ in "signalData" }
        )

        let request = try await NimbusRequest(from: Nimbus.bannerAd(position: "pos", size: .banner).adRequest!.request)
        let deltas = try await interceptor.modifyRequest(request: request)

        #expect(deltas.count == 1)
        #expect(deltas[0].target == .user)
        #expect(deltas[0].key == "admob_gde_signals")
        #expect(deltas[0].value as? String == "signalData")
    }

    @Test func bannerGeneratesCorrectSignalRequest() async throws {
        let adType = AdController.AdRenderType.banner
        var request = try await NimbusRequest(from: Nimbus.bannerAd(position: "pos", size: .banner).adRequest!.request)
        var signalRequest = try adType.adMobSignalRequest(
            adUnitId: "adUnit",
            adaptiveSize: nil,
            bannerSize: request.bannerSize
        ) as? BannerSignalRequest

        #expect(signalRequest != nil)
        assertSignal(request: signalRequest)
        #expect(signalRequest?.adSize.size.width == 320)
        #expect(signalRequest?.adSize.size.height == 50)

        request = try await NimbusRequest(from: Nimbus.bannerAd(position: "pos", size: .mrec).adRequest!.request)
        signalRequest = try adType.adMobSignalRequest(
            adUnitId: "adUnit",
            adaptiveSize: nil,
            bannerSize: request.bannerSize
        ) as? BannerSignalRequest
        #expect(signalRequest != nil)
        assertSignal(request: signalRequest)
        #expect(signalRequest?.adSize.size.width == 300)
        #expect(signalRequest?.adSize.size.height == 250)
    }

    @Test func nativeGeneratesCorrectSignalRequest() async throws {
        let options = AdMobNativeAdOptions(
            disableImageLoading: true,
            shouldRequestMultipleImages: true,
            mediaAspectRatio: .portrait,
            preferredAdChoicesPosition: .bottomLeftCorner,
            customMuteThisAdRequested: true)

        let adType = AdController.AdRenderType.native

        var signalRequest = try adType.adMobSignalRequest(
            adUnitId: "adUnit",
            adaptiveSize: nil,
            nativeAdOptions: options
        ) as? NativeSignalRequest

        #expect(signalRequest != nil)
        assertSignal(request: signalRequest)
        #expect(signalRequest?.isImageLoadingDisabled == options.disableImageLoading)
        #expect(signalRequest?.shouldRequestMultipleImages == options.shouldRequestMultipleImages)
        #expect(signalRequest?.mediaAspectRatio == options.mediaAspectRatio)
        #expect(signalRequest?.preferredAdChoicesPosition == options.preferredAdChoicesPosition)
        #expect(signalRequest?.isCustomMuteThisAdRequested == options.customMuteThisAdRequested)

        // Test default native ad options
        signalRequest = try adType.adMobSignalRequest(
            adUnitId: "adUnit",
            adaptiveSize: nil,
            nativeAdOptions: AdMobNativeAdOptions()
        ) as? NativeSignalRequest

        #expect(signalRequest != nil)
        assertSignal(request: signalRequest)
        #expect(signalRequest?.isImageLoadingDisabled == false)
        #expect(signalRequest?.shouldRequestMultipleImages == false)
        #expect(signalRequest?.mediaAspectRatio == .unknown)
        #expect(signalRequest?.preferredAdChoicesPosition == .topRightCorner)
        #expect(signalRequest?.isCustomMuteThisAdRequested == false)
    }

    @Test func invalidBannerObjectThrownWhenBannerIsMissing() async throws {
        let request = try await NimbusRequest(from: Nimbus.inlineAd(position: "pos").adRequest!.request)

        let error = #expect(throws: NimbusError.self) {
            try AdController.AdRenderType.banner.adMobSignalRequest(
                adUnitId: "adUnit",
                adaptiveSize: nil,
                bannerSize: request.bannerSize
            )
        }
        #expect(error!.domain == .admob)
        #expect(error!.reason == .invalidState)
        #expect(error!.stage == .request)
        #expect(error!.detail == "Ad size is missing")
    }

    @Test func missingNativeAdOptionsThrown() async throws {
        let error = #expect(throws: NimbusError.self) {
            try AdController.AdRenderType.native.adMobSignalRequest(adUnitId: "adUnit", adaptiveSize: nil)
        }

        #expect(error!.domain == .admob)
        #expect(error!.reason == .configuration)
        #expect(error!.stage == .request)
        #expect(error!.detail == "Native ad options are missing")
    }

    @Test func interstitialGeneratesCorrectSignalRequest() async throws {
        let signalRequest = try AdController.AdRenderType.interstitial.adMobSignalRequest(
            adUnitId: "adUnit",
            adaptiveSize: nil
        ) as? InterstitialSignalRequest
        #expect(signalRequest != nil)
        assertSignal(request: signalRequest)
    }

    @Test func rewardedGeneratesCorrectSignalRequest() async throws {
        let signalRequest = try AdController.AdRenderType.rewarded.adMobSignalRequest(
            adUnitId: "adUnit",
            adaptiveSize: nil
        ) as? RewardedSignalRequest
        #expect(signalRequest != nil)
        assertSignal(request: signalRequest)
    }

    // MARK: - Adaptive banners: signal request

    @Test func adaptiveSizeTakesPrecedenceOverBannerSize() async throws {
        let adaptive = inlineAdaptiveBanner(width: 390, maxHeight: 250)

        let signalRequest = try AdController.AdRenderType.banner.adMobSignalRequest(
            adUnitId: "adUnit",
            adaptiveSize: adaptive,
            bannerSize: CGSize(width: 320, height: 50)
        ) as? BannerSignalRequest

        #expect(signalRequest != nil)
        assertSignal(request: signalRequest)
        #expect(signalRequest?.adSize.size.width == 390)
        #expect(signalRequest?.adSize.size.height == 250)
        // The AdSize must be passed through untouched, not rebuilt from its CGSize.
        #expect(signalRequest.map { isAdSizeEqualToSize(size1: $0.adSize, size2: adaptive) } == true)
    }

    @Test func adaptiveSizeWorksWithoutBannerSize() async throws {
        let adaptive = inlineAdaptiveBanner(width: 390, maxHeight: 250)

        let signalRequest = try AdController.AdRenderType.banner.adMobSignalRequest(
            adUnitId: "adUnit",
            adaptiveSize: adaptive,
            bannerSize: nil
        ) as? BannerSignalRequest

        #expect(signalRequest.map { isAdSizeEqualToSize(size1: $0.adSize, size2: adaptive) } == true)
    }

    @Test func adaptiveSizeIgnoredForNonBannerFormats() async throws {
        let adaptive = inlineAdaptiveBanner(width: 390, maxHeight: 250)

        let interstitial = try AdController.AdRenderType.interstitial.adMobSignalRequest(
            adUnitId: "adUnit",
            adaptiveSize: adaptive
        )
        let rewarded = try AdController.AdRenderType.rewarded.adMobSignalRequest(
            adUnitId: "adUnit",
            adaptiveSize: adaptive
        )

        #expect(interstitial is InterstitialSignalRequest)
        #expect(rewarded is RewardedSignalRequest)
    }

    // MARK: - Adaptive banners: interceptor
    //
    // The mock bridge returns a description of the AdSize it was given; that string
    // comes back as the delta's value, so each test asserts on what the bridge saw.
    
    @Test func bannerUsesLargeAnchoredAdaptiveSize() async throws {
        let value = try await bannerSignalValue(adaptiveWidth: .fixed(390))
        let expected = await MainActor.run { largeAnchoredAdaptiveBanner(width: 390) }
        
        #expect(expected.size.width == 390)
        #expect(value == describe(expected))
    }
    
    @Test func dynamicUnitUsesInlineAdaptiveSize() async throws {
        let request = try await NimbusRequest(from: Nimbus.dynamicUnit(position: "pos").adRequest!.request)
        #expect(request.adUnitType == .dynamic)
        
        let value = try await bannerSignalValue(adaptiveWidth: .fixed(390), request: request)
        let expected = await MainActor.run { currentOrientationInlineAdaptiveBanner(width: 390) }
        
        #expect(expected.size.width == 390)
        #expect(value == describe(expected))
    }
    
    @Test func windowWidthIsResolvedAtRequestTime() async throws {
        let value = try await bannerSignalValue(adaptiveWidth: .window)
        
        // The test host may or may not have a window; either way the interceptor must
        // match what AdaptiveWidth.window resolves to right now.
        let expected = await MainActor.run { () -> String in
            guard let width = AdaptiveWidth.window.width, width > 0 else {
                return describe(adSizeFor(cgSize: CGSize(width: 320, height: 50)))
            }
            return describe(largeAnchoredAdaptiveBanner(width: width))
        }
        #expect(value == expected)
    }
    
    @Test(arguments: [nil, .fixed(0), .fixed(-10)] as [AdaptiveWidth?])
    func interceptorFallsBackToBannerSizeWithoutPositiveWidth(adaptiveWidth: AdaptiveWidth?) async throws {
        let value = try await bannerSignalValue(adaptiveWidth: adaptiveWidth)
        
        #expect(value == describe(adSizeFor(cgSize: CGSize(width: 320, height: 50))))
    }
    
    @Test func interceptorIgnoresAdaptiveWidthForNonBannerFormats() async throws {
        let interceptor = AdMobRequestInterceptor(
            adUnitId: "adUnit",
            adRenderType: .rewarded,
            adaptiveWidth: .fixed(390),
            bridge: MockRequestBridge { String(describing: type(of: $0)) }
        )
        
        let request = try await NimbusRequest(from: Nimbus.rewardedAd(position: "pos").adRequest!.request)
        let deltas = try await interceptor.modifyRequest(request: request)
        
        #expect(deltas.first?.value as? String == String(describing: RewardedSignalRequest.self))
    }
    
    // MARK: - Helpers
    
    /// Runs a banner interceptor and returns the description of the `AdSize` the bridge
    /// received. Defaults to a 320x50 `Nimbus.bannerAd` request.
    private func bannerSignalValue(
        adaptiveWidth: AdaptiveWidth?,
        request: NimbusRequest? = nil
    ) async throws -> String? {
        let interceptor = AdMobRequestInterceptor(
            adUnitId: "adUnit",
            adRenderType: .banner,
            adaptiveWidth: adaptiveWidth,
            bridge: MockRequestBridge { describe(($0 as? BannerSignalRequest)?.adSize) }
        )
        
        let nimbusRequest: NimbusRequest
        if let request {
            nimbusRequest = request
        } else {
            nimbusRequest = try await NimbusRequest(from: Nimbus.bannerAd(position: "pos", size: .banner).adRequest!.request)
        }
        let deltas = try await interceptor.modifyRequest(request: nimbusRequest)
        return deltas.first?.value as? String
    }
    
    private func assertSignal(request: SignalRequest?, sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(request?.adUnitID == "adUnit", sourceLocation: sourceLocation)
        #expect(request?.requestAgent == "nimbus", sourceLocation: sourceLocation)
    }
}

private struct SignalError: Error {}

/// Width, height and the SDK's reserved flags. Including the flags means a size
/// rebuilt from its CGSize won't match the adaptive size if the SDK sets them.
private func describe(_ adSize: GoogleMobileAds.AdSize?) -> String {
    guard let adSize else { return "none" }
    return "\(adSize.size.width)x\(adSize.size.height) flags:\(adSize.flags)"
}

private final class MockRequestBridge: AdMobRequestBridgeType {
    let onGenerateSignal: (@Sendable (SignalRequest) async throws -> String)

    init(_ onGenerateSignal: @escaping @Sendable (SignalRequest) async throws -> String) {
        self.onGenerateSignal = onGenerateSignal
    }

    func generateSignal(request: SignalRequest) async throws -> String {
        try await onGenerateSignal(request)
    }
}
