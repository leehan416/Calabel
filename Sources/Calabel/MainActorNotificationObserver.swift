import Foundation

enum MainActorNotificationObserver {
    static func observe(
        center: NotificationCenter,
        name: Notification.Name,
        object: Any? = nil,
        handler: @escaping @MainActor () -> Void
    ) -> NSObjectProtocol {
        center.addObserver(forName: name, object: object, queue: nil) { _ in
            Task { @MainActor in handler() }
        }
    }
}
