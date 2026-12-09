import Foundation

enum AppLanguage: String, CaseIterable {
    case system
    case korean = "ko"
    case english = "en"

    func resolved(preferredLanguages: [String] = Locale.preferredLanguages) -> AppLanguage {
        switch self {
        case .system:
            for preferred in preferredLanguages {
                let identifier = preferred.lowercased()
                if identifier.hasPrefix("ko") { return .korean }
                if identifier.hasPrefix("en") { return .english }
            }
            return .english
        case .korean, .english:
            return self
        }
    }

    var locale: Locale {
        resolved() == .korean ? Locale(identifier: "ko_KR") : Locale(identifier: "en_US")
    }
}

/// How the menu bar countdown is written. English standard labels ("in 1h 30m") are already
/// abbreviated, so English offers only standard and timer.
enum CountdownStyle: String, CaseIterable {
    case standard
    case abbreviated
    case timer

    static func options(for language: AppLanguage) -> [CountdownStyle] {
        language.resolved() == .english ? [.standard, .timer] : allCases
    }

    func resolved(for language: AppLanguage) -> CountdownStyle {
        Self.options(for: language).contains(self) ? self : .standard
    }
}

enum AppTextKey {
    case settingsTitle
    case menuBarSection
    case language
    case languageAccessibility
    case calendarColors
    case calendarColorsAccessibility
    case fontSize
    case fontSizeAccessibility
    case markerSpacing
    case markerSpacingAccessibility
    case markerThickness
    case markerThicknessAccessibility
    case titleLength
    case titleLengthAccessibility
    case titleEllipsis
    case shrinkTitle
    case countdownStyle
    case hideMenuBarTitle
    case statusLookAhead
    case statusLookAheadAccessibility
    case statusLookAheadExplanation
    case calendarSelection
    case noCalendars
    case connectionHeading
    case connectExplanation
    case connectButton
    case connecting
    case accessDeniedTitle
    case accessDeniedExplanation
    case openSystemSettings
    case noUpcomingEvents
    case emptyCountdown
    case connectPrompt
    case calendarSettings
    case openCalendar
    case settings
    case quit
    case allDay
    case emptyDay
    case today
    case tomorrow
    case untitledEvent
    case loginItemPromptTitle
    case loginItemPromptMessage
    case loginItemRegister
    case notNow
    case loginItemApprovalTitle
    case loginItemApprovalMessage
    case openLoginItems
    case loginItemUnavailableTitle
    case loginItemUnavailableMessage
    case showInFinder
    case loginItemFailureTitle
    case loginItemFailureMessage
    case retry
}

struct CalabelLocalizer {
    let language: AppLanguage

    init(_ language: AppLanguage) {
        self.language = language.resolved()
    }

    var locale: Locale { language.locale }

    func text(_ key: AppTextKey) -> String {
        return switch (language, key) {
        case (.korean, .settingsTitle): "설정"
        case (.english, .settingsTitle): "Settings"
        case (.korean, .menuBarSection): "메뉴 막대"
        case (.english, .menuBarSection): "Menu Bar"
        case (.korean, .language): "언어"
        case (.english, .language): "Language"
        case (.korean, .languageAccessibility): "표시 언어"
        case (.english, .languageAccessibility): "Display language"
        case (.korean, .calendarColors): "캘린더 색상 표시"
        case (.english, .calendarColors): "Show calendar colors"
        case (.korean, .calendarColorsAccessibility): "캘린더 색상 표시"
        case (.english, .calendarColorsAccessibility): "Show calendar colors"
        case (.korean, .fontSize): "글자 크기"
        case (.english, .fontSize): "Text size"
        case (.korean, .fontSizeAccessibility): "메뉴 막대 글자 크기"
        case (.english, .fontSizeAccessibility): "Menu bar text size"
        case (.korean, .markerSpacing): "막대와 글자 간격"
        case (.english, .markerSpacing): "Marker spacing"
        case (.korean, .markerSpacingAccessibility): "색상 막대와 글자 사이 간격"
        case (.english, .markerSpacingAccessibility): "Space between marker and text"
        case (.korean, .markerThickness): "색상 막대 두께"
        case (.english, .markerThickness): "Marker thickness"
        case (.korean, .markerThicknessAccessibility): "색상 막대 두께"
        case (.english, .markerThicknessAccessibility): "Marker thickness"
        case (.korean, .titleLength): "제목 최대 길이"
        case (.english, .titleLength): "Maximum title length"
        case (.korean, .titleLengthAccessibility): "메뉴 막대 일정 제목의 최대 글자 수"
        case (.english, .titleLengthAccessibility): "Maximum characters in the menu bar event title"
        case (.korean, .titleEllipsis): "잘린 제목 끝에 … 표시"
        case (.english, .titleEllipsis): "Show … after a shortened title"
        case (.korean, .shrinkTitle): "남은 시간이 길어지면 제목 줄이기"
        case (.english, .shrinkTitle): "Shorten title when the countdown gets longer"
        case (.korean, .countdownStyle): "시간 표기"
        case (.english, .countdownStyle): "Countdown style"
        case (.korean, .hideMenuBarTitle): "메뉴 막대에 제목 숨기기"
        case (.english, .hideMenuBarTitle): "Hide title in the menu bar"
        case (.korean, .statusLookAhead): "일정 표시 범위"
        case (.english, .statusLookAhead): "Show events within"
        case (.korean, .statusLookAheadAccessibility): "메뉴 막대에 일정을 표시할 시간 범위"
        case (.english, .statusLookAheadAccessibility): "Time window for menu bar events"
        case (.korean, .statusLookAheadExplanation): "진행 중인 일정은 항상 표시합니다. 범위 안에 예정된 일정이 없으면 메뉴 막대에서 숨깁니다. 앱을 다시 열면 설정을 볼 수 있습니다."
        case (.english, .statusLookAheadExplanation): "Ongoing events always stay visible. The menu bar hides when no event is within this window. Reopen the app to return to Settings."
        case (.korean, .calendarSelection): "표시할 캘린더"
        case (.english, .calendarSelection): "Calendars to show"
        case (.korean, .noCalendars): "선택할 캘린더가 없습니다."
        case (.english, .noCalendars): "No calendars available."
        case (.korean, .connectionHeading): "캘린더 연결"
        case (.english, .connectionHeading): "Connect Calendar"
        case (.korean, .connectExplanation): "일정을 표시하려면 캘린더 접근을 허용해 주세요."
        case (.english, .connectExplanation): "Allow calendar access to show your events."
        case (.korean, .connectButton): "캘린더 연결"
        case (.english, .connectButton): "Connect Calendar"
        case (.korean, .connecting): "연결 중"
        case (.english, .connecting): "Connecting"
        case (.korean, .accessDeniedTitle): "캘린더 접근이 꺼져 있어요."
        case (.english, .accessDeniedTitle): "Calendar access is off."
        case (.korean, .accessDeniedExplanation): "시스템 설정에서 Calabel의 캘린더 접근을 허용해 주세요."
        case (.english, .accessDeniedExplanation): "Allow Calabel to access Calendar in System Settings."
        case (.korean, .openSystemSettings): "시스템 설정 열기"
        case (.english, .openSystemSettings): "Open System Settings"
        case (.korean, .noUpcomingEvents): "예정된 일정이 없습니다"
        case (.english, .noUpcomingEvents): "No upcoming events"
        case (.korean, .emptyCountdown): "일정 없음"
        case (.english, .emptyCountdown): "No upcoming events"
        case (.korean, .connectPrompt): "캘린더를 연결해 시작하세요"
        case (.english, .connectPrompt): "Connect a calendar to get started"
        case (.korean, .calendarSettings): "캘린더 설정 열기"
        case (.english, .calendarSettings): "Calendar Settings"
        case (.korean, .openCalendar): "캘린더 열기"
        case (.english, .openCalendar): "Open Calendar"
        case (.korean, .settings): "설정…"
        case (.english, .settings): "Settings…"
        case (.korean, .quit): "Calabel 종료"
        case (.english, .quit): "Quit Calabel"
        case (.korean, .allDay): "종일"
        case (.english, .allDay): "All day"
        case (.korean, .emptyDay): "일정 없음"
        case (.english, .emptyDay): "No events"
        case (.korean, .today): "오늘"
        case (.english, .today): "Today"
        case (.korean, .tomorrow): "내일"
        case (.english, .tomorrow): "Tomorrow"
        case (.korean, .untitledEvent): "제목 없는 일정"
        case (.english, .untitledEvent): "Untitled event"
        case (.korean, .loginItemPromptTitle): "로그인할 때 Calabel 열기"
        case (.english, .loginItemPromptTitle): "Open Calabel at login?"
        case (.korean, .loginItemPromptMessage): "Mac에 로그인할 때 Calabel을 자동으로 열 수 있습니다. 로그인 항목에서 언제든지 끌 수 있습니다."
        case (.english, .loginItemPromptMessage): "Calabel can open automatically when you log in. You can turn this off in Login Items at any time."
        case (.korean, .loginItemRegister): "로그인 항목에 추가"
        case (.english, .loginItemRegister): "Add to Login Items"
        case (.korean, .notNow): "나중에"
        case (.english, .notNow): "Not now"
        case (.korean, .loginItemApprovalTitle): "로그인 항목 승인 필요"
        case (.english, .loginItemApprovalTitle): "Login Item Approval Needed"
        case (.korean, .loginItemApprovalMessage): "Calabel이 등록되었습니다. 자동 실행을 사용하려면 시스템 설정의 로그인 항목에서 Calabel을 켜 주세요."
        case (.english, .loginItemApprovalMessage): "Calabel is registered. Turn it on in Login Items in System Settings to start it automatically."
        case (.korean, .openLoginItems): "로그인 항목 열기"
        case (.english, .openLoginItems): "Open Login Items"
        case (.korean, .loginItemUnavailableTitle): "로그인 항목을 사용할 수 없습니다"
        case (.english, .loginItemUnavailableTitle): "Login Item Unavailable"
        case (.korean, .loginItemUnavailableMessage): "Calabel을 응용 프로그램 폴더에 넣고 다시 열면 로그인 항목으로 등록할 수 있습니다."
        case (.english, .loginItemUnavailableMessage): "Move Calabel to Applications and open it there to add it as a login item."
        case (.korean, .showInFinder): "Finder에서 보기"
        case (.english, .showInFinder): "Show in Finder"
        case (.korean, .loginItemFailureTitle): "로그인 항목에 추가하지 못했습니다"
        case (.english, .loginItemFailureTitle): "Couldn’t Add Login Item"
        case (.korean, .loginItemFailureMessage): "앱을 응용 프로그램 폴더에 보관했는지 확인한 뒤 다시 시도해 주세요."
        case (.english, .loginItemFailureMessage): "Keep Calabel in Applications and try again."
        case (.korean, .retry): "다시 시도"
        case (.english, .retry): "Try Again"
        case (.system, _): CalabelLocalizer(.english).text(key)
        }
    }

    func languageName(_ language: AppLanguage) -> String {
        return switch language {
        case .system: self.language == .korean ? "시스템 언어" : "System"
        case .korean: "한국어"
        case .english: "English"
        }
    }

    func characterCount(_ count: Int) -> String {
        language == .korean ? "\(count)자" : "\(count) characters"
    }

    func hourCount(_ hours: Int) -> String {
        if language == .korean { return "\(hours)시간" }
        return "\(hours) \(hours == 1 ? "hour" : "hours")"
    }

    /// Whole seconds between two instants; a positive span under a minute counts as one minute.
    private func countdownSeconds(from start: Date, to end: Date) -> Int {
        let interval = max(0, end.timeIntervalSince(start))
        return interval > 0 && interval < 60 ? 60 : Int(interval)
    }

    func countdownStyleName(_ style: CountdownStyle) -> String {
        return switch (language, style) {
        case (.korean, .standard): "기본 (1시간 30분 후)"
        case (.korean, .abbreviated): "영문 축약 (1h 30m)"
        case (.korean, .timer): "타이머 (1:30 후)"
        case (_, .standard): "Standard (in 1h 30m)"
        case (_, .abbreviated): "Abbreviated (1h 30m)"
        case (_, .timer): "Timer (in 1:30)"
        }
    }

    /// Menu bar countdown in the chosen style; abbreviated upcoming events show only the duration.
    func countdown(_ style: CountdownStyle, ongoing: Bool, from now: Date, to target: Date) -> String {
        let short: String
        switch style.resolved(for: language) {
        case .standard:
            return ongoing ? remainingCountdown(from: now, to: target) : upcomingCountdown(from: now, to: target)
        case .abbreviated:
            short = CalabelLocalizer(.english).durationLabel(from: now, to: target)
        case .timer:
            let seconds = countdownSeconds(from: now, to: target)
            short = "\(seconds / 3_600):\(String(format: "%02d", (seconds % 3_600) / 60))"
        }
        let korean = language == .korean
        if ongoing { return korean ? "\(short) 남음" : "\(short) left" }
        // A bare "1:30" reads like a clock time, so the timer keeps its "후"/"in" marker.
        guard style.resolved(for: language) == .timer else { return short }
        return korean ? "\(short) 후" : "in \(short)"
    }

    func durationLabel(from start: Date, to end: Date) -> String {
        let seconds = countdownSeconds(from: start, to: end)
        let hours = seconds / 3_600
        let minutes = (seconds % 3_600) / 60
        if language == .korean {
            if hours == 0 { return "\(minutes)분" }
            if minutes == 0 { return "\(hours)시간" }
            return "\(hours)시간 \(minutes)분"
        }
        if hours == 0 { return "\(minutes)m" }
        if minutes == 0 { return "\(hours)h" }
        return "\(hours)h \(minutes)m"
    }

    func upcomingCountdown(from now: Date, to start: Date) -> String {
        let duration = durationLabel(from: now, to: start)
        return language == .korean ? "\(duration) 후" : "in \(duration)"
    }

    /// Two-hour upcoming label ("2시간 후", "2:00 후") that sets the steady menu bar width; fixed dates keep it exact.
    func referenceCountdown(_ style: CountdownStyle) -> String {
        countdown(style, ongoing: false, from: Date(timeIntervalSinceReferenceDate: 0), to: Date(timeIntervalSinceReferenceDate: 7_200))
    }

    func remainingCountdown(from now: Date, to end: Date) -> String {
        let duration = durationLabel(from: now, to: end)
        return language == .korean ? "\(duration) 남음" : "\(duration) left"
    }

    func endCountdown(from now: Date, to end: Date) -> String {
        let duration = durationLabel(from: now, to: end)
        return language == .korean ? "\(duration) 후 종료" : "Ends in \(duration)"
    }

    func eventTitle(_ title: String) -> String {
        title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? text(.untitledEvent) : title
    }

    func dayHeading(offset: Int, date: Date, calendar: Calendar = .current) -> String {
        switch offset {
        case 0: return text(.today)
        case 1: return text(.tomorrow)
        default:
            let formatter = DateFormatter()
            formatter.locale = locale
            formatter.calendar = calendar
            formatter.timeZone = calendar.timeZone
            formatter.dateFormat = language == .korean ? "M월 d일 (E)" : "MMM d (EEE)"
            return formatter.string(from: date)
        }
    }

    func eventTime(_ date: Date, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.dateFormat = language == .korean ? "HH:mm" : "h:mm a"
        return formatter.string(from: date)
    }
}
