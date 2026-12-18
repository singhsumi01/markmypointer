import AppKit
import Carbon.HIToolbox

/// Global shortcut via Carbon RegisterEventHotKey (no extra permission needed).
final class HotKey {
    private var ref: EventHotKeyRef?
    private let id: UInt32
    /// Actions by hotkey id, so the ring and spotlight shortcuts can both be registered.
    private static var handlers: [UInt32: () -> Void] = [:]
    private static var installed = false

    init(id: UInt32) {
        self.id = id
    }

    /// Combinations macOS or common apps already use. They are refused so the app never shadows them.
    static let reserved: [(code: UInt32, modifiers: UInt32)] = [
        (12, UInt32(cmdKey)), (13, UInt32(cmdKey)), (4, UInt32(cmdKey)), (46, UInt32(cmdKey)),   // ⌘Q ⌘W ⌘H ⌘M
        (48, UInt32(cmdKey)), (49, UInt32(cmdKey)),                                             // ⌘Tab ⌘Space
        (20, UInt32(cmdKey | shiftKey)), (21, UInt32(cmdKey | shiftKey)), (23, UInt32(cmdKey | shiftKey)), // screenshots
        (49, UInt32(controlKey)),                                                               // ⌃Space
    ]

    static func isReserved(keyCode: UInt32, modifiers: UInt32) -> Bool {
        reserved.contains { $0.code == keyCode && $0.modifiers == modifiers }
    }

    /// Registers the shortcut. Returns false when the system refuses it.
    @discardableResult
    func register(keyCode: UInt32, modifiers: UInt32, action: @escaping () -> Void) -> Bool {
        unregister()
        HotKey.handlers[id] = action
        if !HotKey.installed {
            var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
                var pressed = EventHotKeyID()
                let read = GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                                             nil, MemoryLayout<EventHotKeyID>.size, nil, &pressed)
                if read == noErr { HotKey.handlers[pressed.id]?() }
                return noErr
            }, 1, &spec, nil, nil)
            HotKey.installed = true
        }
        let hotKeyID = EventHotKeyID(signature: OSType(0x5343_4B59), id: id)
        let status = RegisterEventHotKey(keyCode, modifiers, hotKeyID, GetApplicationEventTarget(), 0, &ref)
        return status == noErr
    }

    func unregister() {
        if let r = ref { UnregisterEventHotKey(r); ref = nil }
    }

    static func describe(keyCode: UInt32, modifiers: UInt32) -> String {
        var s = ""
        if modifiers & UInt32(controlKey) != 0 { s += "⌃" }
        if modifiers & UInt32(optionKey) != 0 { s += "⌥" }
        if modifiers & UInt32(shiftKey) != 0 { s += "⇧" }
        if modifiers & UInt32(cmdKey) != 0 { s += "⌘" }
        return s + keyName(keyCode)
    }

    static func carbonModifiers(from f: NSEvent.ModifierFlags) -> UInt32 {
        var m: UInt32 = 0
        if f.contains(.command) { m |= UInt32(cmdKey) }
        if f.contains(.option) { m |= UInt32(optionKey) }
        if f.contains(.control) { m |= UInt32(controlKey) }
        if f.contains(.shift) { m |= UInt32(shiftKey) }
        return m
    }

    static func keyName(_ code: UInt32) -> String {
        let map: [UInt32: String] = [
            0: "A", 1: "S", 2: "D", 3: "F", 4: "H", 5: "G", 6: "Z", 7: "X", 8: "C", 9: "V", 11: "B",
            12: "Q", 13: "W", 14: "E", 15: "R", 16: "Y", 17: "T", 31: "O", 32: "U", 34: "I", 35: "P",
            37: "L", 38: "J", 40: "K", 45: "N", 46: "M", 49: "Space"
        ]
        return map[code] ?? "Key\(code)"
    }
}

extension HotKey {
    /// Lower-case letter for a menu key equivalent, or "" when the key has no single-character form.
    static func menuKey(for code: UInt32) -> String {
        let name = keyName(code)
        return name.count == 1 ? name.lowercased() : ""
    }

    static func menuModifiers(_ m: UInt32) -> NSEvent.ModifierFlags {
        var f: NSEvent.ModifierFlags = []
        if m & UInt32(controlKey) != 0 { f.insert(.control) }
        if m & UInt32(optionKey) != 0 { f.insert(.option) }
        if m & UInt32(shiftKey) != 0 { f.insert(.shift) }
        if m & UInt32(cmdKey) != 0 { f.insert(.command) }
        return f
    }
}
