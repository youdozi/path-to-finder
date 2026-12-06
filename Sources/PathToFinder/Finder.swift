import AppKit
import Carbon
import PathCore

enum Finder {
    static func frontFolder() -> FinderFolder {
        let source = """
        with timeout of 3 seconds
            tell application id "com.apple.finder"
                if not (exists Finder window 1) then return ""
                return POSIX path of (target of Finder window 1 as alias)
            end tell
        end timeout
        """
        var error: NSDictionary?
        let descriptor: NSAppleEventDescriptor? = NSAppleScript(source: source)?.executeAndReturnError(&error)
        guard let path = descriptor?.stringValue else {
            let code = error?[NSAppleScript.errorNumber] as? Int
            return code == Int(errAEEventNotPermitted) || code == Int(errAEPrivilegeError) ? .denied : .unavailable
        }
        if path.isEmpty { return .noWindow }
        return path.hasPrefix("/") ? .folder(path) : .unavailable
    }

    static func perform(_ action: FinderAction) -> Bool {
        switch action {
        case .openFolder(let url):
            // A Finder-rooted viewer also opens package directories without launching them.
            NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: url.path)
        case .selectFile(let url):
            NSWorkspace.shared.selectFile(url.path, inFileViewerRootedAtPath: "")
        }
    }
}
