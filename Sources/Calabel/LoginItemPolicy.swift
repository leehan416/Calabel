import Foundation

enum LoginItemServiceStatus: Equatable {
    case notRegistered
    case enabled
    case requiresApproval
    case notFound
}

enum LoginItemPrompt: Equatable {
    case none
    case alreadyEnabled
    case offerRegistration
    case approvalRequired
    case unavailable
}

enum LoginItemChoice {
    case register
    case openSystemSettings
    case notNow
    case showInFinder
    case retry
}

enum LoginItemRegistrationOutcome: Equatable {
    case enabled
    case requiresApproval
    case notRegistered
    case failed
}

enum LoginItemOfferPolicy {
    static func prompt(status: LoginItemServiceStatus, hasResponded: Bool) -> LoginItemPrompt {
        guard !hasResponded else { return .none }
        return switch status {
        case .notRegistered: .offerRegistration
        case .enabled: .alreadyEnabled
        case .requiresApproval: .approvalRequired
        case .notFound: .unavailable
        }
    }

    static func shouldRemember(
        choice: LoginItemChoice,
        outcome: LoginItemRegistrationOutcome? = nil
    ) -> Bool {
        switch choice {
        case .notNow, .openSystemSettings:
            true
        case .showInFinder, .retry:
            false
        case .register:
            outcome == .enabled || outcome == .requiresApproval
        }
    }
}

struct LoginItemOfferPreferences {
    private let defaults: UserDefaults
    private let responseKey = "loginItemOfferResponded"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var hasResponded: Bool { defaults.bool(forKey: responseKey) }

    func record(_ choice: LoginItemChoice, outcome: LoginItemRegistrationOutcome? = nil) {
        guard LoginItemOfferPolicy.shouldRemember(choice: choice, outcome: outcome) else { return }
        defaults.set(true, forKey: responseKey)
    }
}
