import Carbon

@MainActor
final class GlobalShortcut {
    private var handler: EventHandlerRef?
    private var shortcut: EventHotKeyRef?
    private var action: (() -> Void)?

    func register(action: @escaping () -> Void) -> Bool {
        var event = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let target = GetApplicationEventTarget()
        let context = Unmanaged.passUnretained(self).toOpaque()
        let installed = InstallEventHandler(target, { _, event, context in
            var received = EventHotKeyID()
            guard let event, let context,
                  GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                                    nil, MemoryLayout<EventHotKeyID>.size, nil, &received) == noErr,
                  received.signature == 0x50544644, received.id == 1 else {
                return OSStatus(eventNotHandledErr)
            }
            MainActor.assumeIsolated {
                Unmanaged<GlobalShortcut>.fromOpaque(context).takeUnretainedValue().action?()
            }
            return noErr
        }, 1, &event, context, &handler)
        guard installed == noErr else { return false }

        let identifier = EventHotKeyID(signature: 0x50544644, id: 1) // 'PTFD'
        let modifiers = UInt32(controlKey | optionKey | cmdKey)
        guard RegisterEventHotKey(UInt32(kVK_ANSI_P), modifiers, identifier, target, 0, &shortcut) == noErr else {
            unregister()
            return false
        }
        self.action = action
        return true
    }

    func unregister() {
        if let shortcut { UnregisterEventHotKey(shortcut) }
        if let handler { RemoveEventHandler(handler) }
        shortcut = nil
        handler = nil
        action = nil
    }
}
