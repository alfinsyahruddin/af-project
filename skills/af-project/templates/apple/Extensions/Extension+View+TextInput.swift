import SwiftUI

/// Software keyboard settings. A Mac has a hardware keyboard, so these do nothing there.
extension View {
    func numberPadKeyboard() -> some View {
        #if os(macOS)
        self
        #else
        keyboardType(.numberPad)
        #endif
    }

    func emailKeyboard() -> some View {
        #if os(macOS)
        self
        #else
        keyboardType(.emailAddress)
        #endif
    }

    func noAutocapitalization() -> some View {
        #if os(macOS)
        self
        #else
        textInputAutocapitalization(.never)
        #endif
    }

    func allCharactersCapitalization() -> some View {
        #if os(macOS)
        self
        #else
        textInputAutocapitalization(.characters)
        #endif
    }
}
