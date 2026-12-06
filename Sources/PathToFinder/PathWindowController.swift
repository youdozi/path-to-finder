import AppKit
import PathCore

@MainActor
final class PathWindowController: NSWindowController, NSTextFieldDelegate {
    private let resolver = PathResolver()
    private let field = NSTextField()
    private let mode = NSPopUpButton()
    private let baseButton = NSButton()
    private let baseLabel = NSTextField(labelWithString: "")
    private let pathLabel = NSTextField(labelWithString: "")
    private let statusLabel = NSTextField(wrappingLabelWithString: "")
    private let openButton = NSButton()
    private let projectKey = "projectRoot"
    private var projectRoot: String?
    private var finderFolder = FinderFolder.unread
    private var readingFinder = false

    private var usesFinder: Bool { mode.indexOfSelectedItem == 1 }
    private var relativeBase: RelativeBase { usesFinder ? .finder(finderFolder) : .project(projectRoot) }

    init() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 570, height: 232),
                              styleMask: [.titled, .closable], backing: .buffered, defer: false)
        super.init(window: window)
        projectRoot = UserDefaults.standard.string(forKey: projectKey)
        window.title = "Path to Finder"
        window.isReleasedWhenClosed = false
        window.center()

        field.placeholderString = "/path/to/item, ~/Documents, or ./notes.txt"
        field.setAccessibilityLabel("Path")
        field.usesSingleLineMode = true
        field.isAutomaticTextCompletionEnabled = false
        field.delegate = self

        mode.addItems(withTitles: ["Project Root", "Finder Window"])
        mode.setAccessibilityLabel("Relative paths start from")
        mode.target = self
        mode.action = #selector(changeBase)
        baseButton.bezelStyle = .rounded
        baseButton.target = self
        baseButton.action = #selector(updateBase)
        let row = NSStackView(views: [NSTextField(labelWithString: "Relative paths start from"), mode, baseButton])
        row.spacing = 8

        for label in [baseLabel, pathLabel] {
            label.isSelectable = true
            label.lineBreakMode = .byTruncatingMiddle
            label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            label.textColor = .secondaryLabelColor
        }

        statusLabel.font = NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)
        openButton.bezelStyle = .rounded
        openButton.target = self
        openButton.action = #selector(submit)
        openButton.keyEquivalent = "\r"

        let footer = NSStackView(views: [statusLabel, openButton])
        footer.spacing = 12
        statusLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)
        openButton.setContentCompressionResistancePriority(.required, for: .horizontal)

        let content = NSStackView(views: [field, row, baseLabel, pathLabel, footer])
        content.orientation = .vertical
        content.alignment = .leading
        content.spacing = 9
        content.setCustomSpacing(15, after: field)
        content.setCustomSpacing(13, after: pathLabel)
        content.translatesAutoresizingMaskIntoConstraints = false
        let container = NSView()
        container.addSubview(content)
        window.contentView = container
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: container.topAnchor, constant: 18),
            content.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 18),
            content.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -18),
            content.bottomAnchor.constraint(lessThanOrEqualTo: container.bottomAnchor, constant: -18),
            field.widthAnchor.constraint(equalTo: content.widthAnchor),
            baseLabel.widthAnchor.constraint(equalTo: content.widthAnchor),
            pathLabel.widthAnchor.constraint(equalTo: content.widthAnchor),
            footer.widthAnchor.constraint(equalTo: content.widthAnchor)
        ])
        window.initialFirstResponder = field
        refreshPreview()
    }

    required init?(coder: NSCoder) { nil }

    func showInput() {
        guard let window else { return }
        window.makeKeyAndOrderFront(nil)
        if window.attachedSheet == nil {
            window.makeFirstResponder(field)
        }
        refreshPreview()
    }

    func controlTextDidChange(_ notification: Notification) {
        refreshPreview()
    }

    func controlTextDidBeginEditing(_ notification: Notification) {
        guard let editor = field.currentEditor() as? NSTextView else { return }
        editor.isAutomaticQuoteSubstitutionEnabled = false
        editor.isAutomaticDashSubstitutionEnabled = false
        editor.isAutomaticTextReplacementEnabled = false
        editor.isAutomaticSpellingCorrectionEnabled = false
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        switch commandSelector {
        case #selector(NSResponder.insertNewline(_:)):
            submit()
        case #selector(NSResponder.cancelOperation(_:)):
            window?.performClose(nil)
        default:
            return false
        }
        return true
    }

    @objc private func changeBase() {
        refreshPreview()
        if usesFinder, PathResolver.usesRelativeBase(field.stringValue) { readFinderFolder() }
    }

    @objc private func updateBase() {
        if usesFinder {
            readFinderFolder()
            return
        }
        guard let window else { return }
        let picker = NSOpenPanel()
        picker.title = "Choose Project Root"
        picker.prompt = "Choose"
        picker.canChooseDirectories = true
        picker.canChooseFiles = false
        picker.allowsMultipleSelection = false
        picker.canCreateDirectories = false
        picker.directoryURL = projectRoot.map { URL(fileURLWithPath: $0, isDirectory: true) }
        picker.beginSheetModal(for: window) { [weak self] response in
            guard let self, response == .OK, let url = picker.url else { return }
            projectRoot = url.path
            UserDefaults.standard.set(url.path, forKey: projectKey)
            refreshPreview()
            window.makeFirstResponder(field)
        }
    }

    private func readFinderFolder(then completion: (() -> Void)? = nil) {
        guard !readingFinder else { return }
        readingFinder = true
        refreshPreview()
        Task {
            let folder = await Task.detached(priority: .userInitiated) { Finder.frontFolder() }.value
            finderFolder = folder
            readingFinder = false
            refreshPreview()
            completion?()
        }
    }

    @objc private func submit() {
        let input = field.stringValue
        let preview = resolver.preview(input, relativeTo: relativeBase)
        guard case .success(let action) = preview.result else {
            refreshPreview()
            return
        }
        if usesFinder, PathResolver.usesRelativeBase(input) {
            readFinderFolder { [weak self] in
                guard let self, window?.isVisible == true, usesFinder, field.stringValue == input else { return }
                let updated = resolver.preview(input, relativeTo: relativeBase)
                guard case .success(let currentAction) = updated.result else { return }
                guard updated == preview else {
                    statusLabel.stringValue = "Finder’s front folder or the target changed. Check the path and press Return again."
                    return
                }
                perform(currentAction)
            }
        } else {
            perform(action)
        }
    }

    private func perform(_ action: FinderAction) {
        if !Finder.perform(action) {
            statusLabel.stringValue = "Finder couldn’t show the target. Check that it is still available."
            statusLabel.textColor = .systemRed
        }
    }

    private func refreshPreview() {
        let preview = resolver.preview(field.stringValue, relativeTo: relativeBase)
        let waiting = readingFinder && usesFinder && PathResolver.usesRelativeBase(field.stringValue)
        baseButton.title = usesFinder ? "Refresh Finder Folder" : "Choose Folder…"
        baseButton.isEnabled = !usesFinder || !readingFinder
        baseLabel.stringValue = "Base: \(preview.base.description)"
        baseLabel.toolTip = baseLabel.stringValue
        let pathTitle = preview.path != nil && (try? preview.result.get()) == nil ? "Attempted path" : "Resolved path"
        pathLabel.stringValue = "\(pathTitle): \(preview.path ?? "—")"
        pathLabel.toolTip = pathLabel.stringValue
        openButton.isEnabled = false
        openButton.title = "Show in Finder"
        statusLabel.textColor = .secondaryLabelColor

        if waiting {
            statusLabel.stringValue = "Reading Finder’s front folder…"
            return
        }
        switch preview.result {
        case .success(let action):
            openButton.isEnabled = true
            switch action {
            case .openFolder: openButton.title = "Open Folder in Finder"
            case .selectFile: openButton.title = "Select File in Finder"
            }
            statusLabel.stringValue = "Press Return to continue."
        case .failure(var problem):
            if problem == .empty, usesFinder {
                switch finderFolder {
                case .noWindow: problem = .finderNoWindow
                case .denied: problem = .finderDenied
                case .unavailable: problem = .finderUnavailable
                case .unread, .folder: break
                }
            }
            if problem != .empty && problem != .finderUnread { statusLabel.textColor = .systemRed }
            statusLabel.stringValue = problem.message
        }
    }
}

private extension PathBase {
    var description: String {
        switch self {
        case .absolute: "Absolute path (/)"
        case .home(let path): "Home (\(path))"
        case .project(.none): "Project root (choose a folder)"
        case .project(.some(let path)): "Project root (\(path))"
        case .finder(.folder(let path)): "Finder window (\(path))"
        case .finder: "Finder window"
        }
    }
}

private extension PathProblem {
    var message: String {
        switch self {
        case .empty: "Enter or paste a path with ⌘V."
        case .invalidPath: "This path contains an invalid character or is too long."
        case .unsupportedTilde: "Use ~ or ~/ to start from your home folder."
        case .projectUnset: "Choose a project root folder for relative paths."
        case .projectUnavailable: "The saved project folder is unavailable. Choose it again."
        case .finderUnread: "Click Refresh Finder Folder to read the current folder."
        case .finderNoWindow: "Open a Finder window, then click Refresh Finder Folder."
        case .finderDenied: "Allow Finder in System Settings → Privacy & Security → Automation, then refresh."
        case .finderUnavailable: "Finder’s front window didn’t provide a folder. Open a folder in Finder, then refresh."
        case .missingTarget: "No file or folder exists at this path."
        case .targetInaccessible: "This path is inaccessible. Check permissions and try again."
        case .unsupportedTarget: "This path points to a special filesystem item. Enter a file or folder."
        }
    }
}
