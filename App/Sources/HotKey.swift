import AppKit
import Carbon.HIToolbox
import CalendarMenuCore

/// The one key press that works from anywhere on the Mac, whatever app is in front. It needs no special permission.
final class HotKey {
    static let shared = HotKey()
    private var ref: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private var action: () -> Void = {}

    /// Sets, changes or (with nil) removes the keys. False when the Mac refuses them.
    @discardableResult
    func set(_ combo: KeyCombo?, action: @escaping () -> Void) -> Bool {
        if let ref {
            UnregisterEventHotKey(ref)
            self.ref = nil
        }
        self.action = action
        guard let combo, combo.isUsable else { return true }
        install()
        var modifiers: UInt32 = 0
        if combo.control { modifiers |= UInt32(controlKey) }
        if combo.option { modifiers |= UInt32(optionKey) }
        if combo.shift { modifiers |= UInt32(shiftKey) }
        if combo.command { modifiers |= UInt32(cmdKey) }
        var fresh: EventHotKeyRef?
        let id = EventHotKeyID(signature: 0x414D_434D, id: 1)   // "AMCM"
        guard RegisterEventHotKey(combo.keyCode, modifiers, id, GetEventDispatcherTarget(), 0, &fresh) == noErr, let fresh else { return false }
        ref = fresh
        return true
    }

    private func install() {
        guard handler == nil else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetEventDispatcherTarget(), { _, _, _ -> OSStatus in
            DispatchQueue.main.async { HotKey.shared.action() }
            return noErr
        }, 1, &spec, nil, &handler)
    }

    /// The pressed keys as a combination; nil for Escape.
    static func combo(from event: NSEvent) -> KeyCombo? {
        if event.keyCode == UInt16(kVK_Escape) { return nil }
        let flags = event.modifierFlags
        return KeyCombo(keyCode: UInt32(event.keyCode), key: keyName(event), control: flags.contains(.control),
                        option: flags.contains(.option), shift: flags.contains(.shift), command: flags.contains(.command))
    }

    private static func keyName(_ event: NSEvent) -> String {
        switch Int(event.keyCode) {
        case kVK_Space: return "Space"
        case kVK_Return: return "\u{21A9}"
        case kVK_Tab: return "\u{21E5}"
        case kVK_Delete: return "\u{232B}"
        case kVK_LeftArrow: return "\u{2190}"
        case kVK_RightArrow: return "\u{2192}"
        case kVK_UpArrow: return "\u{2191}"
        case kVK_DownArrow: return "\u{2193}"
        default:
            let text = (event.charactersIgnoringModifiers ?? "").trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            return text.isEmpty || text.unicodeScalars.contains(where: { $0.value >= 0xF700 }) ? "Key \(event.keyCode)" : text
        }
    }
}
