import XCTest
@testable import Anthropic

final class VersionTests: XCTestCase {

    func testTheAdvertisedVersionIsTheLatestReleasedChangelogHeading() throws {
        var root = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 { root.deleteLastPathComponent() }
        let text = try String(contentsOf: root.appendingPathComponent("CHANGELOG.md"), encoding: .utf8)
        let released = text.split(separator: "\n").compactMap { line -> String? in
            guard line.hasPrefix("## ["), !line.hasPrefix("## [Unreleased]"),
                  let end = line.firstIndex(of: "]") else { return nil }
            return String(line[line.index(line.startIndex, offsetBy: 4)..<end])
        }
        XCTAssertEqual(Anthropic.version, released.first)
    }
}
