import SwiftUI
import UIKit
import Intents

// iOS does not let an app switch Do Not Disturb on or off.
// This manager does what the system allows:
//  - keeps the screen awake during a writing session
//  - reads the system Focus status (needs user permission)
//  - tells the UI whether DND is really on, so we can guide the user
final class FocusManager: ObservableObject {
    @Published var sessionActive = false
    @Published var systemFocusOn: Bool? = nil   // nil = unknown / no permission

    func toggleSession() {
        sessionActive.toggle()
        UIApplication.shared.isIdleTimerDisabled = sessionActive
        if sessionActive {
            refreshFocusStatus()
        }
    }

    func endSession() {
        guard sessionActive else { return }
        sessionActive = false
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func refreshFocusStatus() {
        INFocusStatusCenter.default.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                guard let self else { return }
                if status == .authorized {
                    self.systemFocusOn = INFocusStatusCenter.default.focusStatus.isFocused ?? false
                } else {
                    self.systemFocusOn = nil
                }
            }
        }
    }
}
