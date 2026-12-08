import Foundation

struct CalendarItem: Identifiable, Equatable {
    let id: String
    let title: String
    let start: Date
    let end: Date
    let calendarTitle: String
    let colorHex: String
    let isAllDay: Bool
    let calendarItemIdentifier: String?
    let isRecurring: Bool

    init(
        id: String,
        title: String,
        start: Date,
        end: Date,
        calendarTitle: String,
        colorHex: String,
        isAllDay: Bool,
        calendarItemIdentifier: String? = nil,
        isRecurring: Bool = false
    ) {
        self.id = id
        self.title = title
        self.start = start
        self.end = end
        self.calendarTitle = calendarTitle
        self.colorHex = colorHex
        self.isAllDay = isAllDay
        self.calendarItemIdentifier = calendarItemIdentifier
        self.isRecurring = isRecurring
    }

    var isTimed: Bool { !isAllDay }
}

enum EventMoment: Equatable {
    case inProgress(CalendarItem)
    case upcoming(CalendarItem)
    case none
}

enum AgendaLogic {
    static func moment(in events: [CalendarItem], now: Date) -> EventMoment {
        let timed = events.filter { $0.isTimed && $0.start < $0.end }
        if let current = timed
            .filter({ $0.start <= now && now < $0.end })
            .sorted(by: { $0.end == $1.end ? $0.id < $1.id : $0.end < $1.end }).first {
            return .inProgress(current)
        }
        if let next = timed
            .filter({ $0.start > now })
            .sorted(by: { $0.start == $1.start ? $0.id < $1.id : $0.start < $1.start }).first {
            return .upcoming(next)
        }
        return .none
    }

    static func statusMoment(in events: [CalendarItem], now: Date, lookAheadHours: Int) -> EventMoment {
        let moment = moment(in: events, now: now)
        guard case .upcoming(let event) = moment else { return moment }
        let horizonEnd = now.addingTimeInterval(TimeInterval(max(0, lookAheadHours)) * 3_600)
        return event.start <= horizonEnd ? moment : .none
    }

    static func eventQueryEnd(now: Date, agendaEnd: Date, lookAheadHours: Int) -> Date {
        let horizonEnd = now.addingTimeInterval(TimeInterval(max(0, lookAheadHours)) * 3_600)
        // The status item may be hidden; cache through the next day-change refresh, including DST transitions.
        let refreshBufferEnd = horizonEnd.addingTimeInterval(26 * 3_600)
        return max(agendaEnd, refreshBufferEnd)
    }

    static func countdown(
        for moment: EventMoment, now: Date, language: AppLanguage = .korean, style: CountdownStyle = .standard
    ) -> String {
        let localizer = CalabelLocalizer(language)
        switch moment {
        case .none:
            return localizer.text(.emptyCountdown)
        case .inProgress(let event):
            return localizer.countdown(style, ongoing: true, from: now, to: event.end)
        case .upcoming(let event):
            return localizer.countdown(style, ongoing: false, from: now, to: event.start)
        }
    }

    /// With a reference countdown, shortens the title so a longer countdown does not widen the result.
    /// Keeps at least five title characters, so very short titles can still grow.
    static func statusTitle(
        _ title: String, maxLength: Int, showEllipsis: Bool, countdown: String, referenceCountdown: String?,
        width: (String) -> Double
    ) -> String {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        // Counts Characters, so one Hangul syllable is one character; the ellipsis is not counted.
        func label(_ length: Int, _ countdown: String) -> String {
            guard title.count > length else { return "\(title) · \(countdown)" }
            let cut = title.prefix(length).trimmingCharacters(in: .whitespacesAndNewlines)
            return "\(cut)\(showEllipsis ? "…" : "") · \(countdown)"
        }
        var length = min(title.count, maxLength)
        if let referenceCountdown {
            let limit = width(label(length, referenceCountdown))
            while length > 5, width(label(length, countdown)) > limit { length -= 1 }
        }
        return label(length, countdown)
    }

    static func endCountdown(for event: CalendarItem, now: Date, language: AppLanguage = .korean) -> String {
        CalabelLocalizer(language).endCountdown(from: now, to: event.end)
    }

    static func durationLabel(from start: Date, to end: Date, language: AppLanguage = .korean) -> String {
        CalabelLocalizer(language).durationLabel(from: start, to: end)
    }

    static func agendaDays(from now: Date, calendar: Calendar = .current) -> [Date] {
        let today = calendar.startOfDay(for: now)
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
    }

    static func groupedAgenda(
        _ events: [CalendarItem], now: Date, calendar: Calendar = .current
    ) -> [(day: Date, events: [CalendarItem])] {
        agendaDays(from: now, calendar: calendar).map { day in
            let nextDay = calendar.date(byAdding: .day, value: 1, to: day) ?? day
            let dayEvents = events.filter { $0.start < nextDay && $0.end > day }
                .sorted { $0.start < $1.start }
            return (day, dayEvents)
        }
    }
}
