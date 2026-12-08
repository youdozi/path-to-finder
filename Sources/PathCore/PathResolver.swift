import Darwin
import Foundation

public enum FinderFolder: Equatable, Sendable {
    case unread
    case folder(String)
    case noWindow
    case denied
    case unavailable
}

public enum RelativeBase {
    case project(String?)
    case finder(FinderFolder)
}

public enum PathBase: Equatable {
    case absolute
    case home(String)
    case project(String?)
    case finder(FinderFolder)
}

public enum PathProblem: Error, Equatable {
    case empty
    case invalidPath
    case unsupportedTilde
    case projectUnset
    case projectUnavailable
    case finderUnread
    case finderNoWindow
    case finderDenied
    case finderUnavailable
    case missingTarget
    case targetInaccessible
    case unsupportedTarget
}

public enum FinderAction: Equatable {
    case openFolder(URL)
    case selectFile(URL)
}

public struct PathPreview: Equatable {
    public let base: PathBase
    public let path: String?
    public let result: Result<FinderAction, PathProblem>
}

public struct PathResolver {
    private let home: String

    public init(home: String = NSHomeDirectory()) {
        self.home = home
    }

    public static func usesRelativeBase(_ input: String) -> Bool {
        // Check the ASCII markers even when a combining mark joins their grapheme cluster.
        !input.utf8.starts(with: "/".utf8) && !input.utf8.starts(with: "~".utf8)
    }

    public func preview(_ input: String, relativeTo relativeBase: RelativeBase) -> PathPreview {
        let base: PathBase
        if input.utf8.starts(with: "/".utf8) {
            base = .absolute
        } else if input.utf8.starts(with: "~".utf8) {
            base = .home(home)
        } else {
            switch relativeBase {
            case .project(let path): base = .project(path)
            case .finder(let folder): base = .finder(folder)
            }
        }

        guard !input.isEmpty else { return failure(.empty, base: base) }
        guard !input.utf8.contains(0) else { return failure(.invalidPath, base: base) }

        let candidate: String
        switch base {
        case .absolute:
            candidate = input
        case .home(let path):
            guard input == "~" || input.utf8.starts(with: "~/".utf8) else {
                return failure(.unsupportedTilde, base: base)
            }
            candidate = path + input.dropFirst()
        case .project(let path):
            guard let path else { return failure(.projectUnset, base: base) }
            guard path.utf8.starts(with: "/".utf8), case .success(.openFolder) = inspect(path).result else {
                return failure(.projectUnavailable, base: base)
            }
            candidate = path + "/" + input
        case .finder(let folder):
            switch folder {
            case .unread: return failure(.finderUnread, base: base)
            case .noWindow: return failure(.finderNoWindow, base: base)
            case .denied: return failure(.finderDenied, base: base)
            case .unavailable: return failure(.finderUnavailable, base: base)
            case .folder(let path): candidate = path + "/" + input
            }
        }

        let target = inspect(candidate)
        return PathPreview(base: base, path: target.path, result: target.result)
    }

    private func failure(_ problem: PathProblem, base: PathBase) -> PathPreview {
        PathPreview(base: base, path: nil, result: .failure(problem))
    }

    private func inspect(_ path: String) -> (path: String, result: Result<FinderAction, PathProblem>) {
        // Resolve with the filesystem so a symlink followed by /.. uses its actual parent.
        guard let resolved = realpath(path, nil) else {
            return (path, .failure(filesystemProblem(errno)))
        }
        defer { free(resolved) }
        let fullPath = FileManager.default.string(withFileSystemRepresentation: resolved, length: strlen(resolved))
        var info = stat()
        guard stat(resolved, &info) == 0 else {
            return (fullPath, .failure(filesystemProblem(errno)))
        }

        switch info.st_mode & S_IFMT {
        case S_IFDIR:
            return (fullPath, .success(.openFolder(URL(fileURLWithPath: fullPath, isDirectory: true))))
        case S_IFREG:
            guard !path.hasSuffix("/") else { return (path, .failure(.missingTarget)) }
            return (fullPath, .success(.selectFile(URL(fileURLWithPath: fullPath, isDirectory: false))))
        default:
            return (fullPath, .failure(.unsupportedTarget))
        }
    }

    private func filesystemProblem(_ code: Int32) -> PathProblem {
        switch code {
        case ENOENT, ENOTDIR: .missingTarget
        case ENAMETOOLONG, EINVAL: .invalidPath
        default: .targetInaccessible
        }
    }
}
