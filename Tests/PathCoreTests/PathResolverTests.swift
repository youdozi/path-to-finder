import Darwin
import Foundation
import PathCore
import Testing

private final class Fixture {
    let root: URL

    init() throws {
        let temporary = FileManager.default.temporaryDirectory.path
        let resolved = try #require(realpath(temporary, nil))
        defer { free(resolved) }
        let base = URL(fileURLWithPath: String(cString: resolved), isDirectory: true)
        root = base.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
    }

    deinit { try? FileManager.default.removeItem(at: root) }

    func folder(_ path: String) throws -> URL {
        let url = root.appendingPathComponent(path, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    func file(_ path: String) throws -> URL {
        let url = root.appendingPathComponent(path, isDirectory: false)
        try Data().write(to: url)
        return url
    }
}

@Test func directPathsIgnoreUnavailableFinderAndProject() throws {
    let fixture = try Fixture()
    let file = try fixture.file("file name.txt")
    let resolver = PathResolver(home: fixture.root.path)

    let absolute = resolver.preview(file.path, relativeTo: .finder(.denied))
    #expect(absolute.base == .absolute)
    #expect(absolute.path == file.path)
    #expect(absolute.result == .success(.selectFile(file)))

    let home = resolver.preview("~/file name.txt", relativeTo: .project(nil))
    #expect(home.base == .home(fixture.root.path))
    #expect(home.path == file.path)
    #expect(home.result == .success(.selectFile(file)))
    #expect(resolver.preview("~", relativeTo: .finder(.noWindow)).result == .success(.openFolder(fixture.root)))
    #expect(resolver.preview("/", relativeTo: .project(nil)).result == .success(.openFolder(URL(fileURLWithPath: "/"))))
}

@Test func homePathPreservesLeadingCombiningMarkInFileName() throws {
    let fixture = try Fixture()
    let name = "\u{0301}notes.txt"
    let file = try fixture.file(name)
    let resolver = PathResolver(home: fixture.root.path)
    let input = "~/" + name

    #expect(!PathResolver.usesRelativeBase(input))
    let preview = resolver.preview(input, relativeTo: .project(nil))
    #expect(preview.base == .home(fixture.root.path))
    #expect(preview.path == file.path)
    #expect(preview.result == .success(.selectFile(file)))
}

@Test func absolutePathWithLeadingCombiningMarkIgnoresUnsetProject() {
    let input = "/\u{0301}" + UUID().uuidString

    #expect(!PathResolver.usesRelativeBase(input))
    let preview = PathResolver().preview(input, relativeTo: .project(nil))
    #expect(preview.base == .absolute)
    #expect(preview.path == input)
    #expect(preview.result == .failure(.missingTarget))
}

@Test func relativePathsUseTheSelectedBaseAndFilesystemParents() throws {
    let fixture = try Fixture()
    let project = try fixture.folder("Project/Subfolder")
    let finder = try fixture.folder("Finder")
    let projectFile = try fixture.file("Project/Project Notes.txt")
    let finderFile = try fixture.file("Finder/Project Notes.txt")
    let resolver = PathResolver()

    let fromProject = resolver.preview("./../Project Notes.txt", relativeTo: .project(project.path))
    #expect(fromProject.base == .project(project.path))
    #expect(fromProject.path == projectFile.path)
    #expect(fromProject.result == .success(.selectFile(projectFile)))

    let fromFinder = resolver.preview("./Project Notes.txt", relativeTo: .finder(.folder(finder.path)))
    #expect(fromFinder.base == .finder(.folder(finder.path)))
    #expect(fromFinder.path == finderFile.path)
    #expect(fromFinder.result == .success(.selectFile(finderFile)))
    #expect(resolver.preview(".", relativeTo: .project(project.path)).result == .success(.openFolder(project)))
}

@Test func whitespaceAndPercentSequencesAreLiteral() throws {
    let fixture = try Fixture()
    let file = try fixture.file("  100%20 완료.txt ")
    let resolver = PathResolver()
    let preview = resolver.preview(file.lastPathComponent, relativeTo: .project(fixture.root.path))
    #expect(preview.path == file.path)
    #expect(preview.result == .success(.selectFile(file)))
}

@Test func symlinkParentUsesTheResolvedDirectory() throws {
    let fixture = try Fixture()
    let actual = try fixture.folder("Actual/Inner")
    let file = try fixture.file("Actual/notes.txt")
    try FileManager.default.createSymbolicLink(at: fixture.root.appendingPathComponent("link"), withDestinationURL: actual)

    let preview = PathResolver().preview("link/../notes.txt", relativeTo: .project(fixture.root.path))
    #expect(preview.path == file.path)
    #expect(preview.result == .success(.selectFile(file)))
}

@Test(arguments: [
    (FinderFolder.unread, PathProblem.finderUnread),
    (.noWindow, .finderNoWindow),
    (.denied, .finderDenied),
    (.unavailable, .finderUnavailable)
])
func finderLookupStatesPreventExecution(folder: FinderFolder, problem: PathProblem) {
    let preview = PathResolver().preview("./notes.txt", relativeTo: .finder(folder))
    #expect(preview.base == .finder(folder))
    #expect(preview.path == nil)
    #expect(preview.result == .failure(problem))
}

@Test func missingProjectAndTargetsAreDistinct() throws {
    let fixture = try Fixture()
    let resolver = PathResolver()
    let missing = fixture.root.appendingPathComponent("missing").path
    let file = try fixture.file("file")

    #expect(resolver.preview("file", relativeTo: .project(nil)).result == .failure(.projectUnset))
    #expect(resolver.preview("file", relativeTo: .project(missing)).result == .failure(.projectUnavailable))
    #expect(resolver.preview("file", relativeTo: .project(file.path)).result == .failure(.projectUnavailable))

    let preview = resolver.preview("missing", relativeTo: .project(fixture.root.path))
    #expect(preview.path == missing)
    #expect(preview.result == .failure(.missingTarget))
    #expect(resolver.preview(file.path + "/child", relativeTo: .project(nil)).result == .failure(.missingTarget))
    #expect(resolver.preview(file.path + "/", relativeTo: .project(nil)).result == .failure(.missingTarget))
    try FileManager.default.removeItem(at: file)
    #expect(resolver.preview(file.path, relativeTo: .project(nil)).result == .failure(.missingTarget))
}

@Test func invalidAndSpecialPathsCannotExecute() throws {
    let fixture = try Fixture()
    let resolver = PathResolver()
    let fifo = fixture.root.appendingPathComponent("pipe")
    try #require(mkfifo(fifo.path, 0o600) == 0)

    #expect(resolver.preview("", relativeTo: .project(nil)).result == .failure(.empty))
    #expect(resolver.preview("/tmp/nul\0suffix", relativeTo: .project(nil)).result == .failure(.invalidPath))
    #expect(resolver.preview("~other/stuff", relativeTo: .project(nil)).result == .failure(.unsupportedTilde))
    #expect(!PathResolver.usesRelativeBase("~\u{0301}/stuff"))
    #expect(resolver.preview("~\u{0301}/stuff", relativeTo: .project(nil)).result == .failure(.unsupportedTilde))
    #expect(resolver.preview(fifo.path, relativeTo: .project(nil)).result == .failure(.unsupportedTarget))
}
