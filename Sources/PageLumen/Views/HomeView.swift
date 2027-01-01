import AppKit
import TipKit
import UniformTypeIdentifiers
import SwiftUI

struct HomeView: View {
    @Environment(DocumentStore.self) private var store
    let uiTestingImportMode: HomeUITestingMode?
    @State private var isTargeted = false
    @State private var showCapturePermissionHelp = false
    @State private var pendingCaptureMode: ScreenshotCaptureMode = .selectedRegion
    // Re-render when the high-contrast toggle changes so AccessibleStyle.border
    // and AccessibleStyle.panelBackground pick up the new value.
    @AppStorage("boostContrast") private var boostContrast = false
    // ScaledMetric keeps the step pill numbers and InfoTile circles readable
    // when the user increases text size. The base 22 pt stays the default at
    // standard accessibility sizes.
    @ScaledMetric(relativeTo: .body) private var stepCircleSize: CGFloat = 22

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                heroSection
                if shouldShowStatusBanner {
                    homeStatusBanner
                }
                dropZone
                stepCards
            }
            .padding(36)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .background(AccessibleStyle.ambientGradient.ignoresSafeArea())
        .liquidGlassIfAvailable(boostContrast: boostContrast)
        .sheet(isPresented: $showCapturePermissionHelp) {
            capturePermissionHelp
        }
    }

    private var heroSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("STEP 1")
                    .font(.caption.weight(.bold))
                    .tracking(1.2)
                    .foregroundStyle(AccessibleStyle.accentBright)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(AccessibleStyle.accentTint, in: Capsule())
            }

            Text("Add a document")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(AccessibleStyle.primaryText)

            Text("Choose a PDF, screenshot, scan, slide, or image. PageLumen will extract text locally, build a reading order, and send you to review.")
                .font(.title3)
                .foregroundStyle(AccessibleStyle.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var homeStatusBanner: some View {
        Label(store.statusMessage, systemImage: homeStatusSymbol)
            .font(.callout.weight(.medium))
            .foregroundStyle(homeStatusTint)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(homeStatusTint.opacity(0.12), in: RoundedRectangle(cornerRadius: AccessibleStyle.innerCornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: AccessibleStyle.innerCornerRadius)
                    .stroke(homeStatusTint.opacity(0.45))
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("home.status")
            .accessibilityAddTraits(.updatesFrequently)
    }

    private var shouldShowStatusBanner: Bool {
        let value = store.statusMessage.lowercased()
        return ["error", "failed", "cancel", "denied", "unsupported", "clipboard", "could not", "finish or cancel"].contains {
            value.contains($0)
        }
    }

    private var homeStatusSymbol: String {
        store.statusMessage.localizedCaseInsensitiveContains("cancel") ? "xmark.circle" : "exclamationmark.triangle"
    }

    private var homeStatusTint: Color {
        store.statusMessage.localizedCaseInsensitiveContains("cancel") ? AccessibleStyle.secondaryText : AccessibleStyle.warning
    }

    private var dropZone: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(AccessibleStyle.accent.opacity(0.12))
                    .frame(width: 110, height: 110)
                    .blur(radius: 8)
                Image(systemName: "doc.viewfinder")
                    .font(.system(size: 52, weight: .regular))
                    .foregroundStyle(AccessibleStyle.accentGradient)
            }

            VStack(spacing: 6) {
                Text("Drop a file here")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(AccessibleStyle.primaryText)
                Text("Works with PDF, PNG, JPEG, TIFF, and HEIC. You can also import multiple files at once.")
                    .font(.callout)
                    .foregroundStyle(AccessibleStyle.secondaryText)
                    .multilineTextAlignment(.center)
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { importActions }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                    importActions
                }
            }

            if uiTestingImportMode == .importFixture {
                Button("Import Test Fixture") {
                    store.loadSample()
                }
                .accessibilityIdentifier("home.uiTestImportFixture")
                .accessibilityHint("Load the bounded test document and continue to Review.")
            } else if uiTestingImportMode == .permissionDenied {
                Label("Import permission was denied", systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
                    .accessibilityIdentifier("home.importPermissionDenied")
                Text("No document was imported. Try again to continue with the selected file.")
                    .font(.callout)
                    .foregroundStyle(AccessibleStyle.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Try Import Again") {
                    store.loadSample()
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("home.retryImport")
                .accessibilityHint("Retry import without losing the current document.")
            }
        }
        .popoverTip(DropZoneTip(), arrowEdge: .top)
        .frame(maxWidth: .infinity, minHeight: 320)
        .background {
            Group {
                if AccessibleStyle.boostContrast {
                    AccessibleStyle.panelBackground
                } else {
                    AccessibleStyle.heroGradient
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: AccessibleStyle.cornerRadius))
        }
        .overlay {
            RoundedRectangle(cornerRadius: AccessibleStyle.cornerRadius)
                .stroke(
                    isTargeted ? AccessibleStyle.accentBright : AccessibleStyle.border,
                    style: StrokeStyle(lineWidth: isTargeted ? 2.5 : 1.5, dash: [10, 7])
                )
        }
        .shadow(
            color: .black.opacity(isTargeted ? 0.45 : 0.25),
            radius: isTargeted ? 24 : 14,
            y: isTargeted ? 10 : 6
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Document import drop zone")
        .accessibilityHint("Drop supported files here, or use the Open Files, Paste Image, Capture Screen, or Try Demo buttons.")
        .onDrop(of: [.fileURL], isTargeted: $isTargeted) { providers in
            var urls: [URL] = []
            let lock = NSLock()
            let group = DispatchGroup()

            for provider in providers {
                group.enter()
                provider.loadDataRepresentation(forTypeIdentifier: UTType.fileURL.identifier) { data, _ in
                    defer { group.leave() }
                    guard let data,
                          let string = String(data: data, encoding: .utf8),
                          let url = URL(string: string) else {
                        return
                    }
                    lock.lock()
                    urls.append(url)
                    lock.unlock()
                }
            }

            group.notify(queue: .main) {
                let sortedURLs = urls.sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
                store.startImport(urls: sortedURLs)
                announceDropResult(count: sortedURLs.count)
            }

            return true
        }
    }

    @ViewBuilder
    private var importActions: some View {
        Button {
            store.openDocumentPanel()
        } label: {
            Label("Open Files", systemImage: "doc.badge.plus")
        }
        .buttonStyle(.borderedProminent)
        .keyboardShortcut("o", modifiers: [.command])
        .accessibilityIdentifier("home.openFiles")
        .disabled(store.isProcessing)
        .help(store.isProcessing ? "Finish or cancel the current import first" : "Open PDFs, scans, screenshots, or images")

        Button {
            store.pasteImageFromClipboard()
        } label: {
            Label("Paste Image", systemImage: "doc.on.clipboard")
        }
        .accessibilityIdentifier("home.pasteImage")
        .disabled(store.isProcessing)
        .help(store.isProcessing ? "Finish or cancel the current import first" : "Import an image from the clipboard")

        Menu {
            Button("Capture Selected Region") { beginCapture(.selectedRegion) }
            Button("Capture Current Window") { beginCapture(.window) }
        } label: {
            Label("Capture Screen", systemImage: "camera.viewfinder")
        }
        .accessibilityIdentifier("home.captureScreen")
        .disabled(store.isProcessing)
        .help(store.isProcessing ? "Finish or cancel the current import first" : "Capture a screen region or window")

        Button {
            store.loadSample()
        } label: {
            Label("Try Demo", systemImage: "play.circle")
        }
        .accessibilityIdentifier("home.tryDemo")
        .disabled(store.isProcessing)
        .help(store.isProcessing ? "Finish or cancel the current import first" : "Load a local sample document")
    }

    private var capturePermissionHelp: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Allow screen capture", systemImage: "rectangle.inset.filled.and.person.filled")
                .font(.title2.weight(.semibold))
            Text("PageLumen captures only the region or window you choose. macOS asks for Screen Recording permission before the first capture; nothing is uploaded.")
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(AccessibleStyle.secondaryText)
            HStack {
                Button("Cancel") { showCapturePermissionHelp = false }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Open Screen Recording Settings") {
                    store.openScreenRecordingSettings()
                    showCapturePermissionHelp = false
                }
                .buttonStyle(.bordered)
                Button("Continue") {
                    showCapturePermissionHelp = false
                    capture(pendingCaptureMode)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(28)
        .frame(minWidth: 420, idealWidth: 520, maxWidth: 680)
    }

    private func beginCapture(_ mode: ScreenshotCaptureMode) {
        if store.hasScreenCapturePermission {
            capture(mode)
        } else {
            pendingCaptureMode = mode
            showCapturePermissionHelp = true
        }
    }

    private func capture(_ mode: ScreenshotCaptureMode) {
        switch mode {
        case .selectedRegion: store.captureSelectedRegion()
        case .window: store.captureWindow()
        }
    }

    private var stepCards: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 16) {
                infoTiles
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 16)], spacing: 16) {
                infoTiles
            }
        }
    }

    @ViewBuilder
    private var infoTiles: some View {
        InfoTile(number: "1", title: "Add", value: "Open, paste, capture, or drop source files.", stepCircleSize: stepCircleSize)
        InfoTile(number: "2", title: "Process", value: "Watch page thumbnails and OCR progress.", stepCircleSize: stepCircleSize)
        InfoTile(number: "3", title: "Review", value: "Fix OCR text, check page order, and inspect notes.", stepCircleSize: stepCircleSize)
        InfoTile(number: "4", title: "Export", value: "Save Markdown, TXT, HTML, PDF, CSV, or JSON.", stepCircleSize: stepCircleSize)
    }

    private func announceDropResult(count: Int) {
        guard count > 0 else { return }
        let announcement = "Imported \(count) file\(count == 1 ? "" : "s")"
        let application = NSApplication.shared
        let target: Any
        if let window = application.mainWindow {
            target = window
        } else if let menuView = application.mainMenu?.items.first?.view {
            target = menuView
        } else {
            target = application
        }
        NSAccessibility.post(
            element: target,
            notification: .announcementRequested,
            userInfo: [
                .announcement: announcement,
                .priority: NSAccessibilityPriorityLevel.high.rawValue
            ]
        )
    }
}

private struct InfoTile: View {
    let number: String
    let title: String
    let value: String
    let stepCircleSize: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                Circle()
                    .fill(AccessibleStyle.accentGradient)
                Text(number)
                    .font(.callout.weight(.bold))
                    .foregroundStyle(AccessibleStyle.onAccent)
            }
            .frame(width: stepCircleSize, height: stepCircleSize)
            .shadow(color: AccessibleStyle.accent.opacity(0.4), radius: 5, y: 2)

            Text(title)
                .font(.headline)
                .foregroundStyle(AccessibleStyle.primaryText)

            Text(value)
                .font(.callout)
                .foregroundStyle(AccessibleStyle.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .accessiblePanel()
    }
}
