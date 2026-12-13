import SwiftUI

extension View {
    /// Cancel confirms when the sheet is dirty. A dirty sheet also refuses the swipe-down dismiss.
    /// Copy matches Add Manual Entry: "Discard this entry?" / "Discard Changes" / "Keep Editing".
    func entryDiscardPrompt(
        isDirty: Bool,
        isPresented: Binding<Bool>,
        onDiscard: @escaping () -> Void
    ) -> some View {
        confirmationDialog(
            "Discard this entry?",
            isPresented: isPresented,
            titleVisibility: .visible
        ) {
            Button("Discard Changes", role: .destructive, action: onDiscard)
            Button("Keep Editing", role: .cancel) {}
        } message: {
            Text("You have unsaved changes.")
        }
        .interactiveDismissDisabled(isDirty)
    }
}
