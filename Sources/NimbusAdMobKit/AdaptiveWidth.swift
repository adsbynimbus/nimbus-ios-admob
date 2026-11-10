//
//  AdaptiveWidth.swift
//  NimbusAdMobKit
//  Created on 11/6/26
//  Copyright © 2026 Nimbus Advertising Solutions Inc. All rights reserved.
//

import UIKit

/// Where an adaptive banner's width comes from.
enum AdaptiveWidth: Sendable {
    /// A width in points supplied by the publisher.
    case fixed(CGFloat)
    /// The key window's safe-area width, read when the request is made.
    case window

    /// `nil` means the publisher didn't supply a width, so the window's width is used.
    init(width: CGFloat?) {
        if let width {
            self = .fixed(width)
        } else {
            self = .window
        }
    }
    
    /// The width to request, or `nil` when `.window` finds no window (e.g. early in launch).
    @MainActor
    var width: CGFloat? {
        return switch self {
        case .fixed(let value): value
        case .window: Self.currentWindowWidth
        }
    }
    
    /// The safe-area width of the foreground scene's key window. Uses the window rather
    /// than the screen so iPad Split View, Slide Over and Stage Manager are respected.
    @MainActor
    static var currentWindowWidth: CGFloat? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        guard let window = scene?.keyWindow ?? scene?.windows.first else { return nil }
        return window.bounds.inset(by: window.safeAreaInsets).width
    }
}
