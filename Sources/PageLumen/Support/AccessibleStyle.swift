import AppKit
import SwiftUI

/// PageLumen design system.
///
/// A dark-first, Apple-inspired aesthetic built on layered surfaces, a vibrant
/// indigo accent, generous spacing, and subtle depth cues. Every token honors
/// the app's accessibility contract: `boostContrast` sharpens borders and
/// backgrounds for low-vision users, and translucent materials fall back to
/// solid colors when Reduce Transparency is on.
enum AccessibleStyle {
    /// Corner radius used by panels and cards throughout the app.
    static let cornerRadius: CGFloat = 14
    /// Slightly tighter radius for inner elements (chips, badges, thumbnails).
    static let innerCornerRadius: CGFloat = 10
    /// Radius for pill-shaped controls.
    static let pillCornerRadius: CGFloat = 999

    // The high-contrast toggle is read by `border` and `panelBackground` below.
    // Views that need to re-render when the flag flips must bind
    // `@AppStorage("boostContrast")` so SwiftUI invalidates them; this static is
    // the shared value the rest of the UI consults at render time.
    static var boostContrast: Bool = UserDefaults.standard.bool(forKey: "boostContrast")

    /// Keeps the custom design system synchronized with macOS appearance.
    /// The previous palette was dark-only, so a Light-system appearance could
    /// render native controls with black labels on the custom dark surfaces.
    /// AppKit's dynamic color provider lets every token track the active
    /// appearance without forcing a global color scheme.
    private static func adaptive(light: NSColor, dark: NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let bestMatch = appearance.bestMatch(from: [.aqua, .darkAqua])
            let isDark = bestMatch == .darkAqua
            return isDark ? dark : light
        })
    }

    // MARK: - Brand Accent

    /// Vibrant indigo accent — the signature PageLumen brand color.
    static let accent = Color(red: 0.345, green: 0.514, blue: 1.0)
    /// A slightly lighter, more luminous variant for glows and highlights.
    static let accentBright = Color(red: 0.49, green: 0.627, blue: 1.0)
    /// Soft accent used for tinted fills behind icons and chips.
    static let accentTint = Color(red: 0.345, green: 0.514, blue: 1.0).opacity(0.18)
    /// Foreground content placed on the accent gradient.
    static let onAccent = Color.white

    // MARK: - Surface Palette (Dark-First)

    /// Deepest background — the canvas behind every screen.
    static var appBackground: Color {
        adaptive(
            light: NSColor(calibratedWhite: boostContrast ? 0.94 : 0.965, alpha: 1),
            dark: boostContrast ? NSColor(red: 0.05, green: 0.05, blue: 0.07, alpha: 1) : NSColor(red: 0.075, green: 0.078, blue: 0.092, alpha: 1)
        )
    }

    /// Primary panel/card surface — raised one layer above the canvas.
    static var panelBackground: Color {
        adaptive(
            light: boostContrast ? NSColor(calibratedWhite: 0.99, alpha: 1) : NSColor(calibratedWhite: 1, alpha: 1),
            dark: boostContrast ? NSColor(red: 0.11, green: 0.11, blue: 0.13, alpha: 1) : NSColor(red: 0.122, green: 0.125, blue: 0.146, alpha: 1)
        )
    }

    /// Elevated surface — used by toolbars, popovers, and stacked cards.
    static var elevatedBackground: Color {
        adaptive(
            light: boostContrast ? NSColor(calibratedWhite: 0.86, alpha: 1) : NSColor(calibratedWhite: 0.92, alpha: 1),
            dark: boostContrast ? NSColor(red: 0.15, green: 0.15, blue: 0.17, alpha: 1) : NSColor(red: 0.157, green: 0.161, blue: 0.184, alpha: 1)
        )
    }

    /// A brighter floating surface for sheets and menus.
    static var floatingBackground: Color {
        adaptive(
            light: NSColor(calibratedWhite: boostContrast ? 0.82 : 0.96, alpha: 1),
            dark: boostContrast ? NSColor(red: 0.18, green: 0.18, blue: 0.21, alpha: 1) : NSColor(red: 0.188, green: 0.192, blue: 0.216, alpha: 1)
        )
    }

    // MARK: - Text

    /// Primary text color — high contrast white for body content.
    static var primaryText: Color {
        adaptive(light: NSColor(red: 0.09, green: 0.11, blue: 0.16, alpha: 1), dark: NSColor(red: 0.95, green: 0.955, blue: 0.97, alpha: 1))
    }

    /// Secondary text — for captions, subtitles, and metadata.
    static var secondaryText: Color {
        adaptive(light: NSColor(red: 0.28, green: 0.32, blue: 0.4, alpha: 1), dark: NSColor(red: 0.62, green: 0.635, blue: 0.69, alpha: 1))
    }

    /// Tertiary text — for the faintest hints and placeholders.
    static var tertiaryText: Color {
        adaptive(light: NSColor(red: 0.39, green: 0.43, blue: 0.51, alpha: 1), dark: NSColor(red: 0.45, green: 0.46, blue: 0.52, alpha: 1))
    }

    // MARK: - Lines & Borders

    /// Hairline border around panels and dividers.
    static var border: Color {
        adaptive(
            light: boostContrast ? NSColor(red: 0.25, green: 0.29, blue: 0.38, alpha: 1) : NSColor(red: 0.72, green: 0.75, blue: 0.82, alpha: 1),
            dark: boostContrast ? NSColor(red: 0.55, green: 0.56, blue: 0.62, alpha: 1) : NSColor(red: 0.22, green: 0.225, blue: 0.255, alpha: 0.9)
        )
    }

    /// A brighter border used for hover/focus rings.
    static var focusBorder: Color {
        boostContrast
            ? adaptive(
                light: NSColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 1),
                dark: NSColor(red: 0.98, green: 0.985, blue: 1.0, alpha: 1)
            )
            : accentBright.opacity(0.75)
    }

    // MARK: - Status Colors

    /// Selected / active surface tint.
    static var selected: Color {
        accent
    }

    static var warning: Color {
        Color(red: 1.0, green: 0.722, blue: 0.298)
    }

    static var success: Color {
        Color(red: 0.298, green: 0.827, blue: 0.522)
    }

    static var error: Color {
        Color(red: 1.0, green: 0.392, blue: 0.392)
    }

    static var info: Color {
        Color(red: 0.392, green: 0.784, blue: 1.0)
    }

    // MARK: - Gradients

    /// Signature accent gradient for hero buttons and active states.
    static var accentGradient: LinearGradient {
        LinearGradient(
            colors: [accentBright, accent],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Subtle vertical gradient for elevated panels — adds depth without noise.
    static var panelGradient: LinearGradient {
        LinearGradient(
            colors: [adaptive(light: NSColor(calibratedWhite: 1, alpha: 1), dark: NSColor(red: 0.145, green: 0.148, blue: 0.172, alpha: 1)),
                     adaptive(light: NSColor(calibratedWhite: 0.97, alpha: 1), dark: NSColor(red: 0.118, green: 0.121, blue: 0.142, alpha: 1))],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    /// Ambient background gradient — a whisper of accent light from the top.
    static var ambientGradient: LinearGradient {
        LinearGradient(
            colors: [
                accent.opacity(0.10),
                appBackground,
                appBackground
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    /// Hero drop-zone gradient used on the home screen.
    static var heroGradient: LinearGradient {
        LinearGradient(
            colors: [
                accent.opacity(0.16),
                adaptive(light: NSColor(red: 0.565, green: 0.412, blue: 0.922, alpha: 1), dark: NSColor(red: 0.565, green: 0.412, blue: 0.922, alpha: 1)).opacity(0.10),
                Color.clear
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // MARK: - Shadows

    /// Soft shadow for cards resting on the canvas.
    static let cardShadow: (radius: CGFloat, x: CGFloat, y: CGFloat, opacity: Double) =
        (radius: 16, x: 0, y: 6, opacity: 0.35)

    /// Subtle shadow for floating elements (popovers, sheets).
    static let floatingShadow: (radius: CGFloat, x: CGFloat, y: CGFloat, opacity: Double) =
        (radius: 28, x: 0, y: 12, opacity: 0.5)
}

// Accessibility guidelines for future contributors:
// 4.4.1 — View-level animations must be gated on
//         @Environment(\.accessibilityReduceMotion). If a `withAnimation` or
//         `.animation` modifier is added anywhere in the view tree, wrap the
//         conditional motion in a check for `accessibilityReduceMotion == false`
//         so that users who request reduced motion do not see the transition.
// 4.4.2 — Surfaces that use `.regularMaterial`, `.ultraThinMaterial`, or any
//         other translucent material MUST fall back to
//         `AccessibleStyle.panelBackground` (a solid color) when
//         @Environment(\.accessibilityReduceTransparency) is true. The
//         fallback is the same color in both modes today, but the rule ensures
//         we never silently ship a transparent surface that cannot be
//         disabled.

/// Panel surface with a layered dark background, hairline border, and soft shadow.
struct AccessiblePanel: ViewModifier {
    var borderColor: Color = AccessibleStyle.border
    var radius: CGFloat = AccessibleStyle.cornerRadius
    var paddedShadow: Bool = true

    func body(content: Content) -> some View {
        content
            .background {
                Group {
                    if usesHighContrast {
                        AccessibleStyle.panelBackground
                    } else {
                        AccessibleStyle.panelGradient
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: radius))
            }
            .overlay {
                RoundedRectangle(cornerRadius: radius)
                    .stroke(usesHighContrast ? AccessibleStyle.focusBorder : borderColor, lineWidth: 1)
            }
            .shadow(
                color: Color.black.opacity(paddedShadow ? AccessibleStyle.cardShadow.opacity : 0),
                radius: paddedShadow ? AccessibleStyle.cardShadow.radius : 0,
                x: AccessibleStyle.cardShadow.x,
                y: AccessibleStyle.cardShadow.y
            )
    }

    private var usesHighContrast: Bool {
        AccessibleStyle.boostContrast || NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
    }
}

/// Toolbar / banner surface with an elevated background and a bottom hairline.
struct AccessibleToolbarSurface: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(AccessibleStyle.elevatedBackground)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast ? AccessibleStyle.focusBorder : AccessibleStyle.border)
                    .frame(height: 1)
            }
    }
}

extension View {
    func accessiblePanel(
        borderColor: Color = AccessibleStyle.border,
        radius: CGFloat = AccessibleStyle.cornerRadius,
        paddedShadow: Bool = true
    ) -> some View {
        modifier(AccessiblePanel(borderColor: borderColor, radius: radius, paddedShadow: paddedShadow))
    }

    func accessibleToolbarSurface() -> some View {
        modifier(AccessibleToolbarSurface())
    }

    /// Applies Liquid Glass material on macOS 26+ when accessibility settings allow.
    /// The environment value is read at render time so Reduce Transparency is
    /// honored even when callers use the default arguments.
    func liquidGlassIfAvailable(boostContrast: Bool = false, reduceTransparency: Bool? = nil) -> some View {
        modifier(LiquidGlassModifier(boostContrast: boostContrast, explicitReduceTransparency: reduceTransparency))
    }

    /// Renders primary-styled text using the design system's primary color.
    func primaryTextStyle() -> some View {
        foregroundStyle(AccessibleStyle.primaryText)
    }

    /// Renders secondary-styled text using the design system's secondary color.
    func secondaryTextStyle() -> some View {
        foregroundStyle(AccessibleStyle.secondaryText)
    }
}

private struct LiquidGlassModifier: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var environmentReduceTransparency
    let boostContrast: Bool
    let explicitReduceTransparency: Bool?

    private var reduceTransparency: Bool {
        explicitReduceTransparency ?? environmentReduceTransparency
    }

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *), !boostContrast, !NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast, !reduceTransparency {
            content.background(.regularMaterial)
        } else {
            content
        }
    }
}
