import AppKit
import Combine
import EventKit
import ServiceManagement

@main
@MainActor
struct CalabelApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate(demo: CommandLine.arguments.contains("--demo"))
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let store: CalendarStore
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private var timer: Timer?
    private var subscriptions = Set<AnyCancellable>()
    private var notificationObservers: [NSObjectProtocol] = []
    private var settingsWindowController: SettingsWindowController?
    private let demo: Bool

    init(demo: Bool) {
        self.demo = demo
        store = CalendarStore(demo: demo)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let identifier = Bundle.main.bundleIdentifier,
           NSRunningApplication.runningApplications(withBundleIdentifier: identifier).count > 1 {
            NSApplication.shared.terminate(nil)
            return
        }
        statusItem.menu = menu
        menu.delegate = self
        store.$events.receive(on: RunLoop.main).sink { [weak self] _ in self?.updateMenu() }.store(in: &subscriptions)
        store.$showCalendarColors.receive(on: RunLoop.main).sink { [weak self] _ in self?.updateMenu() }.store(in: &subscriptions)
        store.$menuBarFontSize.receive(on: RunLoop.main).sink { [weak self] _ in self?.updateMenu() }.store(in: &subscriptions)
        store.$markerTextSpacing.receive(on: RunLoop.main).sink { [weak self] _ in self?.updateMenu() }.store(in: &subscriptions)
        store.$markerThickness.receive(on: RunLoop.main).sink { [weak self] _ in self?.updateMenu() }.store(in: &subscriptions)
        store.$lookAheadHours.receive(on: RunLoop.main).sink { [weak self] _ in self?.updateMenu() }.store(in: &subscriptions)
        store.$menuBarTitleLength.receive(on: RunLoop.main).sink { [weak self] _ in self?.updateMenu() }.store(in: &subscriptions)
        store.$showTitleEllipsis.receive(on: RunLoop.main).sink { [weak self] _ in self?.updateMenu() }.store(in: &subscriptions)
        store.$shrinkTitleForCountdown.receive(on: RunLoop.main).sink { [weak self] _ in self?.updateMenu() }.store(in: &subscriptions)
        store.$countdownStyle.receive(on: RunLoop.main).sink { [weak self] _ in self?.updateMenu() }.store(in: &subscriptions)
        store.$hideMenuBarTitle.receive(on: RunLoop.main).sink { [weak self] _ in self?.updateMenu() }.store(in: &subscriptions)
        store.$language.receive(on: RunLoop.main).sink { [weak self] _ in self?.updateMenu() }.store(in: &subscriptions)
        store.$connected.receive(on: RunLoop.main).sink { [weak self] _ in self?.updateMenu() }.store(in: &subscriptions)
        store.$accessDenied.receive(on: RunLoop.main).sink { [weak self] _ in self?.updateMenu() }.store(in: &subscriptions)
        notificationObservers.append(
            MainActorNotificationObserver.observe(
                center: NSWorkspace.shared.notificationCenter,
                name: NSWorkspace.didWakeNotification
            ) { [weak self] in self?.refreshAfterWake() }
        )
        notificationObservers.append(
            MainActorNotificationObserver.observe(
                center: .default,
                name: .NSCalendarDayChanged
            ) { [weak self] in self?.refreshAfterWake() }
        )
        notificationObservers.append(
            MainActorNotificationObserver.observe(
                center: .default,
                name: NSLocale.currentLocaleDidChangeNotification
            ) { [weak self] in self?.systemLocaleChanged() }
        )
        updateMenu()
        if CommandLine.arguments.contains("--settings") {
            openSettings()
        } else if !demo && !statusItem.isVisible {
            var preferences = CalendarPreferences()
            if !preferences.hasShownStartupSettings {
                preferences.hasShownStartupSettings = true
                openSettings()
            }
        }
        if !demo {
            Task { @MainActor [weak self] in
                await Task.yield()
                self?.presentLoginItemOfferIfNeeded()
            }
        }
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.updateMenu() }
        }
    }

    func menuWillOpen(_ menu: NSMenu) {
        store.refresh()
        updateMenu()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        store.refresh()
        updateMenu()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        openSettings()
        return true
    }

    private func updateMenu() {
        let now = Date()
        let localizer = CalabelLocalizer(store.resolvedLanguage)
        let moment = AgendaLogic.moment(in: store.events, now: now)
        let statusMoment = AgendaLogic.statusMoment(in: store.events, now: now, lookAheadHours: store.lookAheadHours)
        menu.removeAllItems()
        let statusText: String
        switch statusMoment {
        case .inProgress(let event): statusText = "\(localizer.eventTitle(event.title)) · \(AgendaLogic.endCountdown(for: event, now: now, language: store.resolvedLanguage))"
        case .upcoming(let event): statusText = "\(localizer.eventTitle(event.title)) · \(AgendaLogic.countdown(for: statusMoment, now: now, language: store.resolvedLanguage))"
        case .none: statusText = store.connected ? localizer.text(.noUpcomingEvents) : localizer.text(.connectPrompt)
        }
        let status = NSMenuItem(title: statusText, action: nil, keyEquivalent: "")
        status.isEnabled = false
        menu.addItem(status)
        menu.addItem(.separator())

        if !store.connected {
            let action = NSMenuItem(title: localizer.text(store.accessDenied ? .calendarSettings : .connectButton), action: #selector(connectOrSettings), keyEquivalent: "")
            action.target = self
            menu.addItem(action)
        } else {
            let days = AgendaLogic.groupedAgenda(store.events, now: now)
            let visibleDays = days.enumerated().filter { $0.offset == 0 || !$0.element.events.isEmpty }
            for day in visibleDays {
                let title = localizer.dayHeading(offset: day.offset, date: day.element.day)
                let heading = NSMenuItem(title: title, action: nil, keyEquivalent: "")
                heading.isEnabled = false
                menu.addItem(heading)
                for event in day.element.events {
                    let time: String
                    if event.isAllDay { time = localizer.text(.allDay) }
                    else { time = localizer.eventTime(event.start) }
                    let rowText = "\(time) · \(localizer.eventTitle(event.title))"
                    let row = NSMenuItem(title: rowText, action: #selector(openEvent(_:)), keyEquivalent: "")
                    row.target = self
                    row.representedObject = event
                    if store.showCalendarColors {
                        row.image = CalendarMarker.image(color: NSColor(hex: event.colorHex), thickness: store.markerThickness, height: 17)
                    }
                    menu.addItem(row)
                }
                if day.element.events.isEmpty {
                    let empty = NSMenuItem(title: "    \(localizer.text(.emptyDay))", action: nil, keyEquivalent: "")
                    empty.isEnabled = false
                    menu.addItem(empty)
                }
            }
            menu.addItem(.separator())
        }
        menu.addItem(.separator())
        let openCalendar = NSMenuItem(title: localizer.text(.openCalendar), action: #selector(openCalendarApp), keyEquivalent: "")
        openCalendar.target = self
        menu.addItem(openCalendar)
        let settings = NSMenuItem(title: localizer.text(.settings), action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: localizer.text(.quit), action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
        // Equal-width digits keep the item from shifting as the countdown ticks.
        let statusFont = NSFont.monospacedDigitSystemFont(ofSize: store.menuBarFontSize, weight: .medium)
        let summary: String
        switch statusMoment {
        case .inProgress(let event), .upcoming(let event):
            let countdown = AgendaLogic.countdown(
                for: moment, now: now, language: store.resolvedLanguage, style: store.countdownStyle
            )
            summary = store.hideMenuBarTitle ? countdown : AgendaLogic.statusTitle(
                localizer.eventTitle(event.title),
                maxLength: store.menuBarTitleLength,
                showEllipsis: store.showTitleEllipsis,
                countdown: countdown,
                referenceCountdown: store.shrinkTitleForCountdown ? localizer.referenceCountdown(store.countdownStyle) : nil,
                width: { ($0 as NSString).size(withAttributes: [.font: statusFont]).width }
            )
        case .none: summary = "Calabel"
        }
        statusItem.isVisible = statusMoment != .none
        if let button = statusItem.button {
            button.image = statusMarker(statusMoment)
            button.imagePosition = .imageLeft
            button.imageHugsTitle = true
            button.imageScaling = .scaleProportionallyDown
            button.title = summary
            button.font = statusFont
            button.toolTip = statusText
            button.setAccessibilityLabel(statusText)
        }
    }

    @objc private func connectOrSettings() {
        if store.accessDenied {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") { NSWorkspace.shared.open(url) }
        } else {
            Task { await store.connect(); updateMenu() }
        }
    }

    @objc private func openCalendarApp() {
        guard let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.iCal") else { return }
        NSWorkspace.shared.openApplication(at: appURL, configuration: NSWorkspace.OpenConfiguration())
    }

    @objc private func openEvent(_ sender: NSMenuItem) {
        guard let event = sender.representedObject as? CalendarItem else { return }
        guard let url = EventURLBuilder.make(for: event), NSWorkspace.shared.open(url) else {
            openCalendarApp()
            return
        }
    }

    @objc private func openSettings() {
        store.refresh()
        if settingsWindowController == nil {
            settingsWindowController = SettingsWindowController(store: store)
        }
        settingsWindowController?.present()
    }

    @objc private func quit() { NSApplication.shared.terminate(nil) }

    private func refreshAfterWake() { store.refresh(); updateMenu() }

    private func systemLocaleChanged() {
        store.systemLanguageDidChange()
        updateMenu()
    }

    private func presentLoginItemOfferIfNeeded() {
        guard !demo else { return }
        let service = SMAppService.mainApp
        let preferences = LoginItemOfferPreferences()
        let status = loginItemStatus(service.status)
        let prompt = LoginItemOfferPolicy.prompt(status: status, hasResponded: preferences.hasResponded)
        let localizer = CalabelLocalizer(store.resolvedLanguage)

        switch prompt {
        case .none:
            return
        case .alreadyEnabled:
            preferences.record(.register, outcome: .enabled)
        case .offerRegistration:
            let response = presentAlert(
                title: localizer.text(.loginItemPromptTitle),
                message: localizer.text(.loginItemPromptMessage),
                buttons: [localizer.text(.loginItemRegister), localizer.text(.notNow)]
            )
            if response == .alertFirstButtonReturn {
                registerAtLogin(service: service, preferences: preferences, localizer: localizer)
            } else {
                preferences.record(.notNow)
            }
        case .approvalRequired:
            presentApprovalInstructions(preferences: preferences, localizer: localizer)
        case .unavailable:
            presentUnavailableInstructions(localizer: localizer)
        }
    }

    private func registerAtLogin(
        service: SMAppService,
        preferences: LoginItemOfferPreferences,
        localizer: CalabelLocalizer
    ) {
        while true {
            do {
                try service.register()
            } catch {
                switch loginItemStatus(service.status) {
                case .enabled:
                    preferences.record(.register, outcome: .enabled)
                    return
                case .requiresApproval:
                    preferences.record(.register, outcome: .requiresApproval)
                    presentApprovalInstructions(preferences: preferences, localizer: localizer)
                    return
                case .notFound:
                    presentUnavailableInstructions(localizer: localizer)
                    return
                case .notRegistered:
                    if shouldRetryLoginRegistration(localizer: localizer) { continue }
                    return
                }
            }

            switch loginItemStatus(service.status) {
            case .enabled:
                preferences.record(.register, outcome: .enabled)
            case .requiresApproval:
                preferences.record(.register, outcome: .requiresApproval)
                presentApprovalInstructions(preferences: preferences, localizer: localizer)
            case .notFound:
                presentUnavailableInstructions(localizer: localizer)
            case .notRegistered:
                if shouldRetryLoginRegistration(localizer: localizer) { continue }
            }
            return
        }
    }

    private func shouldRetryLoginRegistration(localizer: CalabelLocalizer) -> Bool {
        presentAlert(
            title: localizer.text(.loginItemFailureTitle),
            message: localizer.text(.loginItemFailureMessage),
            buttons: [localizer.text(.retry), localizer.text(.notNow)]
        ) == .alertFirstButtonReturn
    }

    private func presentApprovalInstructions(
        preferences: LoginItemOfferPreferences,
        localizer: CalabelLocalizer
    ) {
        let response = presentAlert(
            title: localizer.text(.loginItemApprovalTitle),
            message: localizer.text(.loginItemApprovalMessage),
            buttons: [localizer.text(.openLoginItems), localizer.text(.notNow)]
        )
        if response == .alertFirstButtonReturn {
            SMAppService.openSystemSettingsLoginItems()
            preferences.record(.openSystemSettings)
        } else {
            preferences.record(.notNow)
        }
    }

    private func presentUnavailableInstructions(
        localizer: CalabelLocalizer
    ) {
        let response = presentAlert(
            title: localizer.text(.loginItemUnavailableTitle),
            message: localizer.text(.loginItemUnavailableMessage),
            buttons: [localizer.text(.showInFinder), localizer.text(.notNow)]
        )
        if response == .alertFirstButtonReturn {
            NSWorkspace.shared.selectFile(
                Bundle.main.bundleURL.path,
                inFileViewerRootedAtPath: Bundle.main.bundleURL.deletingLastPathComponent().path
            )
        }
    }

    private func presentAlert(title: String, message: String, buttons: [String]) -> NSApplication.ModalResponse {
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = title
        alert.informativeText = message
        for button in buttons {
            alert.addButton(withTitle: button)
        }
        NSApp.activate(ignoringOtherApps: true)
        return alert.runModal()
    }

    private func loginItemStatus(_ status: SMAppService.Status) -> LoginItemServiceStatus {
        switch status {
        case .notRegistered: .notRegistered
        case .enabled: .enabled
        case .requiresApproval: .requiresApproval
        case .notFound: .notFound
        @unknown default: .notFound
        }
    }

    private func statusMarker(_ moment: EventMoment) -> NSImage? {
        guard store.showCalendarColors else { return nil }
        let color: NSColor
        switch moment {
        case .inProgress(let event), .upcoming(let event): color = NSColor(hex: event.colorHex)
        case .none: color = .secondaryLabelColor
        }
        return CalendarMarker.image(
            color: color,
            thickness: store.markerThickness,
            height: 17,
            trailingSpacing: store.markerTextSpacing
        )
    }
}

enum CalendarMarker {
    static func image(color: NSColor, thickness: CGFloat, height: CGFloat, trailingSpacing: CGFloat = 0) -> NSImage {
        let size = NSSize(width: thickness + trailingSpacing, height: height)
        let marker = NSImage(size: size, flipped: false) { _ in
            color.setFill()
            let bar = NSRect(x: 0, y: 1, width: thickness, height: max(0, height - 2))
            let radius = min(thickness / 2, 2)
            NSBezierPath(roundedRect: bar, xRadius: radius, yRadius: radius).fill()
            return true
        }
        marker.isTemplate = false
        return marker
    }
}

private extension NSColor {
    convenience init(hex: String) {
        let clean = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        let value = UInt64(clean, radix: 16) ?? 0x7E8A99
        self.init(red: CGFloat((value >> 16) & 0xff) / 255, green: CGFloat((value >> 8) & 0xff) / 255, blue: CGFloat(value & 0xff) / 255, alpha: 1)
    }
}
