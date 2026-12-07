import AppKit
import Darwin

@MainActor
private func markerImage(thickness: CGFloat, spacing: CGFloat) -> NSImage {
    let size = NSSize(width: thickness + spacing, height: 17)
    let image = NSImage(size: size, flipped: false) { _ in
        NSColor.systemPurple.setFill()
        let bar = NSRect(x: 0, y: 1, width: thickness, height: 15)
        let radius = min(thickness / 2, 2)
        NSBezierPath(roundedRect: bar, xRadius: radius, yRadius: radius).fill()
        return true
    }
    image.isTemplate = false
    return image
}

@MainActor
private func geometry(button: NSStatusBarButton) -> String {
    let bounds = button.bounds
    let cell = button.cell
    let titleRect = cell?.titleRect(forBounds: bounds) ?? .zero
    let imageRect = cell?.imageRect(forBounds: bounds) ?? .zero
    let measuredTitle = button.title.size(withAttributes: [.font: button.font ?? .systemFont(ofSize: 12)])
    return "bounds=\(NSStringFromRect(bounds)) cell=\(cell.map { NSStringFromSize($0.cellSize) } ?? "nil") titleRect=\(NSStringFromRect(titleRect)) measuredTitle=\(NSStringFromSize(measuredTitle)) imageRect=\(NSStringFromRect(imageRect)) imageSize=\(button.image.map { NSStringFromSize($0.size) } ?? "nil")"
}

@MainActor
private final class ProbeDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var observationTimer: Timer?
    private var timerTick = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem = item
        guard let button = item.button else {
            fputs("Probe failed: status item has no button.\n", stderr)
            NSStatusBar.system.removeStatusItem(item)
            exit(EXIT_FAILURE)
        }
        button.imagePosition = .imageLeft
        button.imageHugsTitle = true
        button.imageScaling = .scaleProportionallyDown

        if CommandLine.arguments.contains("--observe-timer") {
            beginTimerObservation(item: item, button: button)
            return
        }

        let titles = [
            "업무 · 7시간 59분 남음",
            "업무 · 8시간 남음",
            "회의 준비와 제품 검토 · 59분 남음",
            "업무 🧪 · 7시간 59분 남음"
        ]
        var observations = 0
        for fontSize: CGFloat in [10, 12, 18] {
            for thickness: CGFloat in [1, 3, 8] {
                for spacing: CGFloat in [0, 4, 16] {
                    for title in titles {
                        // Exercise the current app's image → title → font mutation order.
                        button.image = markerImage(thickness: thickness, spacing: spacing)
                        button.title = title
                        button.font = .systemFont(ofSize: fontSize, weight: .medium)
                        let label = "font=\(fontSize) marker=\(thickness)+\(spacing)"
                        print("immediate \(label) \(geometry(button: button))")
                        observations += 1
                        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.002))
                        print("next-loop \(label) \(geometry(button: button))")
                        observations += 1
                    }
                }
            }
        }

        // Match the observed numeric appearance settings without reading user preferences.
        for title in titles {
            button.image = markerImage(thickness: 4, spacing: 7)
            button.title = title
            button.font = .systemFont(ofSize: 13, weight: .medium)
            let label = "matching-stored-appearance font=13 marker=4+7"
            print("immediate \(label) \(geometry(button: button))")
            observations += 1
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.002))
            print("next-loop \(label) \(geometry(button: button))")
            observations += 1
        }

        // Same text with changed font, marker hidden/shown, and repeated unchanged values.
        button.title = "업무 · 7시간 59분 남음"
        button.font = .systemFont(ofSize: 10, weight: .medium)
        button.image = nil
        item.isVisible = false
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.002))
        item.isVisible = true
        button.image = markerImage(thickness: 3, spacing: 4)
        button.font = .systemFont(ofSize: 18, weight: .medium)
        print("visibility/font transition \(geometry(button: button))")
        observations += 1
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.002))
        print("visibility/font next-loop \(geometry(button: button))")
        observations += 1

        // Model a burst of synchronous menu refreshes from several publishers.
        for index in 0..<100 {
            let thickness = [CGFloat(1), 3, 8][index % 3]
            let spacing = [CGFloat(0), 4, 16][index % 3]
            button.image = markerImage(thickness: thickness, spacing: spacing)
            button.title = titles[index % titles.count]
            button.font = .systemFont(ofSize: [CGFloat(10), 12, 18][index % 3], weight: .medium)
        }
        print("100-update burst immediate \(geometry(button: button))")
        observations += 1
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.002))
        print("100-update burst next-loop \(geometry(button: button))")
        observations += 1
        for _ in 0..<1_000 {
            button.image = markerImage(thickness: 3, spacing: 4)
            button.title = "업무 · 7시간 59분 남음"
            button.font = .systemFont(ofSize: 18, weight: .medium)
        }
        print("repeated-value immediate \(geometry(button: button))")
        observations += 1
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.002))
        print("repeated-value next-loop \(geometry(button: button))")
        observations += 1

        print("Collected \(observations) immediate/deferred geometry snapshots; item length=\(item.length). Values are measurements only; menu-bar neighbor overlap is not observable through this status-item geometry.")
        NSStatusBar.system.removeStatusItem(item)
        NSApplication.shared.terminate(nil)
    }

    private func beginTimerObservation(item: NSStatusItem, button: NSStatusBarButton) {
        button.image = markerImage(thickness: 3, spacing: 4)
        button.title = "업무 · 8시간 남음"
        button.font = .systemFont(ofSize: 12, weight: .medium)
        print("timer observation started; interval=30s; ticks=30; \(geometry(button: button))")
        fflush(stdout)

        observationTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else {
                    fputs("Timer probe failed: delegate was released before completion.\n", stderr)
                    exit(EXIT_FAILURE)
                }
                self.recordTimerTick()
            }
        }
    }

    private func recordTimerTick() {
        guard let button = statusItem?.button else {
            failTimerObservation("status button disappeared before completion")
        }
        timerTick += 1
        let totalMinutesRemaining = max(0, 480 - timerTick / 2)
        let hoursRemaining = totalMinutesRemaining / 60
        let minutesRemaining = totalMinutesRemaining % 60
        let countdown = if hoursRemaining > 0 && minutesRemaining > 0 {
            "\(hoursRemaining)시간 \(minutesRemaining)분"
        } else if hoursRemaining > 0 {
            "\(hoursRemaining)시간"
        } else {
            "\(minutesRemaining)분"
        }
        button.image = markerImage(thickness: 3, spacing: 4)
        button.title = "업무 · \(countdown) 남음"
        button.font = .systemFont(ofSize: 12, weight: .medium)
        print("timer tick=\(timerTick) phase=timer \(geometry(button: button))")
        fflush(stdout)

        let tick = timerTick
        DispatchQueue.main.async { [weak self] in
            Task { @MainActor in
                guard let self else {
                    fputs("Timer probe failed: delegate was released before deferred sample.\n", stderr)
                    exit(EXIT_FAILURE)
                }
                self.recordDeferredTimerSample(tick: tick)
            }
        }
    }

    private func recordDeferredTimerSample(tick: Int) {
        guard let button = statusItem?.button else {
            failTimerObservation("status button disappeared before deferred sample")
        }
        print("timer tick=\(tick) phase=next-main-queue \(geometry(button: button))")
        fflush(stdout)
        guard tick == 30 else { return }

        observationTimer?.invalidate()
        observationTimer = nil
        if let item = statusItem {
            NSStatusBar.system.removeStatusItem(item)
            statusItem = nil
        }
        print("timer observation complete; ticks=30")
        fflush(stdout)
        NSApplication.shared.terminate(nil)
    }

    private func failTimerObservation(_ reason: String) -> Never {
        observationTimer?.invalidate()
        if let item = statusItem {
            NSStatusBar.system.removeStatusItem(item)
            statusItem = nil
        }
        fputs("Timer probe failed: \(reason).\n", stderr)
        exit(EXIT_FAILURE)
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
MainActor.assumeIsolated {
    let delegate = ProbeDelegate()
    app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
}
