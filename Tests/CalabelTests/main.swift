import Foundation
import Dispatch

@main
struct AgendaLogicChecks {
    static func main() async {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        var checkCount = 0
        func item(_ id: String = "a", start: TimeInterval = 0, end: TimeInterval = 3_600, allDay: Bool = false) -> CalendarItem {
            CalendarItem(id: id, title: id, start: now.addingTimeInterval(start), end: now.addingTimeInterval(end), calendarTitle: "Work", colorHex: "#5588FF", isAllDay: allDay)
        }
        func expect(_ condition: @autoclosure () -> Bool, _ rule: String) {
            checkCount += 1
            guard condition() else { fputs("FAIL: \(rule)\n", stderr); exit(1) }
        }

        let callbackOnMainActor = await notificationCallbackRunsOnMainActor()
        expect(callbackOnMainActor, "background-posted notification callback runs on the main actor")

        expect(AgendaLogic.moment(in: [item()], now: now) == .inProgress(item()), "start is in progress")
        expect(AgendaLogic.moment(in: [item()], now: now.addingTimeInterval(3_600)) == .none, "end is exclusive")
        let ongoing = item("ongoing", start: -600, end: 900)
        let next = item("next", start: 60, end: 1_000)
        expect(AgendaLogic.moment(in: [next, ongoing], now: now) == .inProgress(ongoing), "ongoing wins over upcoming")
        let sooner = item("sooner", start: 300, end: 600)
        let later = item("later", start: 900, end: 1_800)
        let allDay = item("all-day", start: -100, end: 99_000, allDay: true)
        expect(AgendaLogic.moment(in: [later, allDay, sooner], now: now) == .upcoming(sooner), "soonest timed event wins")
        let sameTimeA = item("a-first", start: 300, end: 900)
        let sameTimeB = item("b-second", start: 300, end: 1_200)
        expect(AgendaLogic.moment(in: [sameTimeB, sameTimeA], now: now) == .upcoming(sameTimeA), "same-start tie breaks by identifier")
        expect(AgendaLogic.moment(in: [allDay], now: now) == .none, "all-day does not drive countdown")
        expect(AgendaLogic.moment(in: [], now: now) == .none, "empty event list has no moment")
        let withinLookAhead = item("within-look-ahead", start: 43_200, end: 46_800)
        let beyondLookAhead = item("beyond-look-ahead", start: 43_201, end: 46_800)
        expect(
            AgendaLogic.statusMoment(in: [withinLookAhead], now: now, lookAheadHours: 12) == .upcoming(withinLookAhead),
            "status includes an upcoming event exactly at its horizon"
        )
        expect(
            AgendaLogic.statusMoment(in: [beyondLookAhead], now: now, lookAheadHours: 12) == .none,
            "status hides an event just beyond its horizon"
        )
        expect(
            AgendaLogic.statusMoment(in: [item("far-current", start: -60, end: 100_000)], now: now, lookAheadHours: 1) ==
                .inProgress(item("far-current", start: -60, end: 100_000)),
            "ongoing event remains visible regardless of its end time"
        )
        expect(
            AgendaLogic.statusMoment(in: [item("all-day-far", start: 60, end: 90_000, allDay: true)], now: now, lookAheadHours: 12) == .none,
            "all-day event does not make status visible"
        )
        let agendaEnd = now.addingTimeInterval(7 * 86_400)
        expect(
            AgendaLogic.eventQueryEnd(now: now, agendaEnd: agendaEnd, lookAheadHours: 168) ==
                now.addingTimeInterval((168 + 26) * 3_600),
            "event fetch extends beyond the maximum status horizon until the daily refresh"
        )
        expect(AgendaLogic.countdown(for: .upcoming(item(start: 30)), now: now) == "1분 후", "positive sub-minute duration rounds up")
        expect(AgendaLogic.countdown(for: .upcoming(item(start: 18_540)), now: now) == "5시간 9분 후", "hour and minute label")
        expect(AgendaLogic.countdown(for: .inProgress(item()), now: now) == "1시간 남음", "ongoing label")
        expect(AgendaLogic.countdown(for: .none, now: now) == "일정 없음", "empty label")

        let reference = CalabelLocalizer(.korean).referenceCountdown(.standard)
        expect(reference == "2시간 후", "reference countdown is a whole-hour label")
        expect(CalabelLocalizer(.korean).referenceCountdown(.timer) == "2:00 후", "timer reference countdown")

        let ko = CalabelLocalizer(.korean), en = CalabelLocalizer(.english)
        func offset(_ seconds: TimeInterval) -> Date { now.addingTimeInterval(seconds) }
        expect(ko.countdown(.standard, ongoing: false, from: now, to: offset(5_400)) == "1시간 30분 후", "Korean standard style")
        expect(ko.countdown(.abbreviated, ongoing: false, from: now, to: offset(5_400)) == "1h 30m", "Korean abbreviated upcoming")
        expect(ko.countdown(.abbreviated, ongoing: true, from: now, to: offset(5_400)) == "1h 30m 남음", "Korean abbreviated ongoing")
        expect(ko.countdown(.timer, ongoing: false, from: now, to: offset(5_400)) == "1:30 후", "Korean timer upcoming")
        expect(en.countdown(.timer, ongoing: false, from: now, to: offset(5_400)) == "in 1:30", "English timer upcoming")
        expect(ko.countdown(.timer, ongoing: true, from: now, to: offset(5_400)) == "1:30 남음", "Korean timer ongoing")
        expect(en.countdown(.timer, ongoing: true, from: now, to: offset(5_400)) == "1:30 left", "English timer ongoing")
        expect(ko.countdown(.timer, ongoing: false, from: now, to: offset(2_700)) == "0:45 후", "timer under an hour")
        expect(ko.countdown(.timer, ongoing: false, from: now, to: offset(36_300)) == "10:05 후", "timer pads minutes")
        expect(ko.countdown(.timer, ongoing: false, from: now, to: offset(30)) == "0:01 후", "timer rounds a sub-minute span up")
        expect(en.countdown(.abbreviated, ongoing: false, from: now, to: offset(5_400)) == "in 1h 30m", "English falls back to standard")
        expect(CountdownStyle.options(for: .english) == [.standard, .timer], "English offers standard and timer")
        expect(CountdownStyle.options(for: .korean) == [.standard, .abbreviated, .timer], "Korean offers all styles")
        expect(AgendaLogic.countdown(for: .inProgress(item()), now: now, style: .timer) == "1:00 남음", "agenda countdown uses the style")
        func statusTitle(_ title: String, _ countdown: String, reference: String?, ellipsis: Bool = false) -> String {
            AgendaLogic.statusTitle(title, maxLength: 10, showEllipsis: ellipsis, countdown: countdown, referenceCountdown: reference, width: { Double($0.count) })
        }
        expect(statusTitle("abcdefghijkl", "1시간 59분 후", reference: nil) == "abcdefghij · 1시간 59분 후", "title only obeys its maximum when shrinking is off")
        expect(statusTitle("abcdefghijkl", "2시간 후", reference: reference) == "abcdefghij · 2시간 후", "reference countdown keeps the full title")
        expect(statusTitle("abcdefghijkl", "1시간 59분 후", reference: reference) == "abcdef · 1시간 59분 후", "longer countdown takes its width from the title")
        expect(statusTitle("abcdef", "1시간 59분 후", reference: reference) == "abcde · 1시간 59분 후", "shrinking keeps five title characters")
        expect(statusTitle("회의", "1시간 59분 후", reference: reference) == "회의 · 1시간 59분 후", "short title is never shortened")
        let korean = "가나다라마바사아자차카타"
        expect(statusTitle(korean, "2시간 후", reference: nil) == "가나다라마바사아자차 · 2시간 후", "Hangul syllables count as one character each")
        expect(statusTitle(korean, "2시간 후", reference: nil, ellipsis: true) == "가나다라마바사아자차… · 2시간 후", "ellipsis follows the full character count")
        expect(
            statusTitle(korean.decomposedStringWithCanonicalMapping, "2시간 후", reference: nil) == "가나다라마바사아자차 · 2시간 후",
            "decomposed Hangul counts whole syllables"
        )
        expect(statusTitle("각닭밖 QA 👨‍👩‍👧회의실 예약", "2시간 후", reference: nil) == "각닭밖 QA 👨‍👩‍👧회의 · 2시간 후", "mixed Hangul, Latin, spaces, and emoji count visible characters")
        expect(statusTitle("가나다라마바사아자차", "2시간 후", reference: nil, ellipsis: true) == "가나다라마바사아자차 · 2시간 후", "title at its maximum has no ellipsis")
        expect(statusTitle("가나다라마바사아자 차카", "2시간 후", reference: nil, ellipsis: true) == "가나다라마바사아자… · 2시간 후", "no space remains before the ellipsis")
        expect(statusTitle("  회의\n", "2시간 후", reference: nil, ellipsis: true) == "회의 · 2시간 후", "surrounding whitespace is not counted")
        expect(statusTitle(korean, "1시간 59분 후", reference: reference, ellipsis: true) == "가나다라마바… · 1시간 59분 후", "shrinking accounts for the ellipsis")

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let days = AgendaLogic.agendaDays(from: now, calendar: calendar)
        expect(days.count == 7, "agenda covers seven local days")
        let overnight = item("overnight", start: -60, end: 86_460)
        let groups = AgendaLogic.groupedAgenda([overnight], now: now, calendar: calendar)
        expect(groups[0].events == [overnight] && groups[1].events == [overnight], "overnight event appears in both days")

        let domain = "Calabel.Settings.Test"
        let defaults = UserDefaults(suiteName: domain)!
        defaults.removePersistentDomain(forName: domain)
        var preferences = CalendarPreferences(defaults: defaults)
        expect(preferences.showCalendarColors, "calendar colors default to on")
        preferences.showCalendarColors = false
        expect(!CalendarPreferences(defaults: defaults).showCalendarColors, "calendar color preference persists")
        expect(preferences.menuBarFontSize == 12, "menu bar font size defaults to 12 points")
        expect(preferences.markerTextSpacing == 4, "marker spacing defaults to 4 points")
        expect(preferences.markerThickness == 3, "marker thickness defaults to 3 points")
        expect(preferences.lookAheadHours == 12, "status look-ahead defaults to 12 hours")
        expect(preferences.menuBarTitleLength == 22, "title length defaults to 22 characters")
        expect(!preferences.shrinkTitleForCountdown, "title shrinking defaults to off")
        expect(preferences.showTitleEllipsis, "title ellipsis defaults to on")
        expect(preferences.countdownStyle == .standard, "countdown style defaults to standard")
        expect(!preferences.hideMenuBarTitle, "menu bar title is shown by default")
        expect(!preferences.hasShownStartupSettings, "startup Settings presentation starts unshown")
        expect(preferences.language == .system, "language defaults to system")
        preferences.menuBarFontSize = 16
        preferences.markerTextSpacing = 9
        preferences.markerThickness = 6
        preferences.lookAheadHours = 48
        preferences.menuBarTitleLength = 40
        preferences.shrinkTitleForCountdown = true
        preferences.showTitleEllipsis = false
        preferences.countdownStyle = .timer
        preferences.hideMenuBarTitle = true
        preferences.hasShownStartupSettings = true
        preferences.language = .english
        var restoredPreferences = CalendarPreferences(defaults: defaults)
        expect(restoredPreferences.menuBarFontSize == 16, "menu bar font size persists")
        expect(restoredPreferences.markerTextSpacing == 9, "marker spacing persists")
        expect(restoredPreferences.markerThickness == 6, "marker thickness persists")
        expect(restoredPreferences.lookAheadHours == 48, "status look-ahead persists")
        expect(restoredPreferences.menuBarTitleLength == 40, "title length persists")
        expect(restoredPreferences.shrinkTitleForCountdown, "title shrinking persists")
        expect(!restoredPreferences.showTitleEllipsis, "title ellipsis persists")
        expect(restoredPreferences.countdownStyle == .timer, "countdown style persists")
        expect(restoredPreferences.hideMenuBarTitle, "hidden menu bar title persists")
        expect(restoredPreferences.hasShownStartupSettings, "startup Settings presentation is remembered")
        expect(restoredPreferences.language == .english, "language persists")
        restoredPreferences.menuBarFontSize = 30
        restoredPreferences.markerTextSpacing = -3
        restoredPreferences.markerThickness = 0
        restoredPreferences.lookAheadHours = 0
        restoredPreferences.menuBarTitleLength = 0
        expect(CalendarPreferences(defaults: defaults).menuBarFontSize == 18, "menu bar font size clamps to maximum")
        expect(CalendarPreferences(defaults: defaults).markerTextSpacing == 0, "marker spacing clamps to minimum")
        expect(CalendarPreferences(defaults: defaults).markerThickness == 1, "marker thickness clamps to minimum")
        expect(CalendarPreferences(defaults: defaults).lookAheadHours == 1, "status look-ahead clamps to minimum")
        expect(CalendarPreferences(defaults: defaults).menuBarTitleLength == 5, "title length clamps to minimum")
        restoredPreferences.markerThickness = 30
        restoredPreferences.lookAheadHours = 200
        restoredPreferences.menuBarTitleLength = 200
        expect(CalendarPreferences(defaults: defaults).markerThickness == 8, "marker thickness clamps to maximum")
        expect(CalendarPreferences(defaults: defaults).lookAheadHours == 168, "status look-ahead clamps to maximum")
        expect(CalendarPreferences(defaults: defaults).menuBarTitleLength == 60, "title length clamps to maximum")
        defaults.set(Double.nan, forKey: "menuBarFontSize")
        expect(CalendarPreferences(defaults: defaults).menuBarFontSize == 12, "non-finite stored font size uses default")
        preferences.menuBarFontSize = Double.nan
        expect(CalendarPreferences(defaults: defaults).menuBarFontSize == 12, "non-finite font size writes the default")
        defaults.set("unknown", forKey: "appLanguage")
        expect(CalendarPreferences(defaults: defaults).language == .system, "invalid stored language falls back to system")
        defaults.set("unknown", forKey: "countdownStyle")
        expect(CalendarPreferences(defaults: defaults).countdownStyle == .standard, "invalid stored countdown style falls back to standard")

        let loginOfferDomain = "Calabel.LoginItem.Test"
        let loginOfferDefaults = UserDefaults(suiteName: loginOfferDomain)!
        loginOfferDefaults.removePersistentDomain(forName: loginOfferDomain)
        let loginOfferPreferences = LoginItemOfferPreferences(defaults: loginOfferDefaults)
        expect(!loginOfferPreferences.hasResponded, "login offer starts unanswered")
        expect(LoginItemOfferPolicy.prompt(status: .notRegistered, hasResponded: false) == .offerRegistration, "unregistered app offers login item once")
        expect(LoginItemOfferPolicy.prompt(status: .requiresApproval, hasResponded: false) == .approvalRequired, "pending approval directs user to System Settings")
        expect(LoginItemOfferPolicy.prompt(status: .notFound, hasResponded: false) == .unavailable, "missing service has actionable state")
        expect(LoginItemOfferPolicy.prompt(status: .enabled, hasResponded: false) == .alreadyEnabled, "already enabled login item is accepted")
        expect(LoginItemOfferPolicy.prompt(status: .notRegistered, hasResponded: true) == .none, "remembered choice prevents re-offer")
        expect(!LoginItemOfferPolicy.shouldRemember(choice: .register, outcome: .failed), "registration failure stays retryable")
        expect(!LoginItemOfferPolicy.shouldRemember(choice: .register, outcome: .notRegistered), "no-op registration stays retryable")
        expect(LoginItemOfferPolicy.shouldRemember(choice: .register, outcome: .enabled), "successful registration is remembered")
        expect(LoginItemOfferPolicy.shouldRemember(choice: .register, outcome: .requiresApproval), "approval request is remembered without re-registering")
        expect(LoginItemOfferPolicy.shouldRemember(choice: .notNow), "explicit decline is remembered")
        expect(LoginItemOfferPolicy.shouldRemember(choice: .openSystemSettings), "opening approval settings is remembered")
        loginOfferPreferences.record(.register, outcome: .failed)
        expect(!LoginItemOfferPreferences(defaults: loginOfferDefaults).hasResponded, "failed attempt does not persist a response")
        loginOfferPreferences.record(.register, outcome: .enabled)
        expect(LoginItemOfferPreferences(defaults: loginOfferDefaults).hasResponded, "successful registration persists a response")
        loginOfferDefaults.removePersistentDomain(forName: loginOfferDomain)

        expect(AppLanguage.system.resolved(preferredLanguages: ["ko-KR"]) == .korean, "system Korean preference resolves to Korean")
        expect(AppLanguage.system.resolved(preferredLanguages: ["en-US"]) == .english, "system English preference resolves to English")
        expect(AppLanguage.system.resolved(preferredLanguages: ["fr-FR", "ko-KR"]) == .korean, "system selects first supported preferred language")
        expect(AppLanguage.system.resolved(preferredLanguages: ["fr-FR"]) == .english, "system falls back to English without supported preference")
        expect(AppLanguage.korean.resolved(preferredLanguages: ["en-US"]) == .korean, "explicit Korean overrides system preference")
        expect(AppLanguage.english.resolved(preferredLanguages: ["ko-KR"]) == .english, "explicit English overrides system preference")

        expect(AgendaLogic.durationLabel(from: now, to: now, language: .english) == "0m", "English zero duration")
        expect(AgendaLogic.durationLabel(from: now, to: now.addingTimeInterval(30), language: .english) == "1m", "English sub-minute duration rounds up")
        expect(AgendaLogic.countdown(for: .upcoming(item(start: 18_540)), now: now, language: .english) == "in 5h 9m", "English upcoming countdown")
        expect(AgendaLogic.countdown(for: .inProgress(item(start: -600, end: 2_400)), now: now, language: .english) == "40m left", "English ongoing countdown")
        expect(AgendaLogic.endCountdown(for: item(end: 2_400), now: now, language: .english) == "Ends in 40m", "English end label")
        expect(AgendaLogic.countdown(for: .none, now: now, language: .english) == "No upcoming events", "English empty countdown")
        var dateCalendar = Calendar(identifier: .gregorian)
        dateCalendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let localizer = CalabelLocalizer(.english)
        let testDate = Date(timeIntervalSince1970: 1_792_627_200)
        expect(localizer.dayHeading(offset: 2, date: testDate, calendar: dateCalendar) == "Oct 22 (Thu)", "English agenda date locale")
        expect(localizer.eventTime(testDate, timeZone: TimeZone(secondsFromGMT: 0)!) == "12:00 AM", "English agenda time locale")
        expect(localizer.text(.today) == "Today" && localizer.text(.tomorrow) == "Tomorrow", "English day headings")
        expect(localizer.hourCount(1) == "1 hour" && localizer.hourCount(12) == "12 hours", "English look-ahead value uses singular and plural units")
        expect(CalabelLocalizer(.korean).hourCount(12) == "12시간", "Korean look-ahead value uses compact hour unit")
        expect(localizer.eventTitle("  ") == "Untitled event", "English untitled-event placeholder")
        expect(localizer.text(.allDay) == "All day" && localizer.text(.emptyDay) == "No events", "English agenda empty states")
        expect(localizer.text(.accessDeniedExplanation).contains("System Settings"), "English permission state")
        expect(localizer.languageName(.system) == "System" && localizer.languageName(.korean) == "한국어", "localized language choices")

        let linkEvent = CalendarItem(
            id: "store-id/event-id", title: "Link", start: Date(timeIntervalSince1970: 0), end: Date(timeIntervalSince1970: 60),
            calendarTitle: "Work", colorHex: "#5588FF", isAllDay: false,
            calendarItemIdentifier: "calendar-uuid/calendar-id/event-uuid", isRecurring: false
        )
        expect(
            EventURLBuilder.make(for: linkEvent, timeZone: TimeZone(secondsFromGMT: 0)!)?.absoluteString ==
                "ical://ekevent/calendar-uuid/calendar-id/event-uuid?method=show&options=more",
            "Calendar event link uses calendar item identifier"
        )
        let escapedLinkEvent = CalendarItem(
            id: "escaped", title: "Escaped", start: linkEvent.start, end: linkEvent.end,
            calendarTitle: "Work", colorHex: "#5588FF", isAllDay: false,
            calendarItemIdentifier: "calendar?uuid#section%2F/event", isRecurring: false
        )
        expect(
            EventURLBuilder.make(for: escapedLinkEvent)?.absoluteString ==
                "ical://ekevent/calendar%3Fuuid%23section%252F/event?method=show&options=more",
            "event URL identifier escapes query and fragment delimiters while retaining path separators"
        )
        let recurring = CalendarItem(
            id: "recurring-occurrence", title: "Recurring", start: Date(timeIntervalSince1970: 0), end: Date(timeIntervalSince1970: 60),
            calendarTitle: "Work", colorHex: "#5588FF", isAllDay: false,
            calendarItemIdentifier: "calendar-id/event-id", isRecurring: true
        )
        expect(
            EventURLBuilder.make(for: recurring, timeZone: TimeZone(secondsFromGMT: 0)!)?.absoluteString ==
                "ical://ekevent/19700101T000000Z/calendar-id/event-id?method=show&options=more",
            "recurring event link identifies the occurrence in UTC"
        )
        let allDayOccurrence = CalendarItem(
            id: "all-day-occurrence", title: "All day", start: Date(timeIntervalSince1970: 0), end: Date(timeIntervalSince1970: 86_400),
            calendarTitle: "Work", colorHex: "#5588FF", isAllDay: true,
            calendarItemIdentifier: "calendar-id/event-id", isRecurring: true
        )
        expect(
            EventURLBuilder.make(for: allDayOccurrence, timeZone: TimeZone(secondsFromGMT: 9 * 3_600)!)?.absoluteString ==
                "ical://ekevent/19700101T090000Z/calendar-id/event-id?method=show&options=more",
            "all-day recurring event link uses local wall time"
        )
        let unlinked = CalendarItem(
            id: "demo", title: "Demo", start: Date(timeIntervalSince1970: 0), end: Date(timeIntervalSince1970: 60),
            calendarTitle: "Work", colorHex: "#5588FF", isAllDay: false
        )
        expect(EventURLBuilder.make(for: unlinked) == nil, "event without Calendar identifier has no deep link")
        defaults.removePersistentDomain(forName: domain)
        print("PASS: \(checkCount) deterministic checks")
    }

    @MainActor
    private static func notificationCallbackRunsOnMainActor() async -> Bool {
        let center = NotificationCenter()
        let name = Notification.Name("Calabel.NotificationMainActor.Test")
        var observer: NSObjectProtocol?
        let callbackOnMainThread = await withCheckedContinuation { continuation in
            observer = MainActorNotificationObserver.observe(center: center, name: name) {
                continuation.resume(returning: Thread.isMainThread)
            }
            DispatchQueue.global(qos: .userInitiated).async {
                center.post(name: name, object: nil)
            }
        }
        if let observer { center.removeObserver(observer) }
        return callbackOnMainThread
    }
}
