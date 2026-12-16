import XCTest
import Anthropic
import AnthropicTestSupport

/// URLSession on macOS leaves a header off the request when its value has a line break in it,
/// at the end or inside, and says nothing (observed 2026-12-16 against a local socket, for three
/// header names). `additionalHeaders` is the one place a caller hands this SDK header values, so a
/// value read from a file (an `anthropic-beta` list, say) is trimmed, and a line break inside one
/// is refused, as the API key's is.
final class AdditionalHeaderWhitespaceTests: XCTestCase {

    private func sent(headers: [String: String]) async -> (headers: [String: String]?, requests: Int, error: Error?) {
        let mock = MockHTTPClient()
        mock.handler = { _ in HTTPResponse(statusCode: 200, body: MockResponses.singleMessage) }
        let client = AnthropicClient(configuration: ClientConfiguration(
            apiKey: "sk-test", maxRetries: 0, additionalHeaders: headers, httpClient: mock
        ))
        do {
            _ = try await client.messages.create(MessageRequest(model: .claudeSonnet5, messages: [.user("hi")], maxTokens: 8))
            return (mock.recordedRequests.first?.headers, mock.recordedRequests.count, nil)
        } catch {
            return (mock.recordedRequests.first?.headers, mock.recordedRequests.count, error)
        }
    }

    func testATrailingNewlineIsNotSent() async {
        let result = await sent(headers: ["x-extra": "beta-a,beta-b\n"])
        XCTAssertNil(result.error)
        XCTAssertEqual(result.headers?["x-extra"], "beta-a,beta-b")
    }

    func testSpacesAndCarriageReturnsAroundAValueAreNotSent() async {
        let result = await sent(headers: ["x-extra": " \tvalue \r\n"])
        XCTAssertNil(result.error)
        XCTAssertEqual(result.headers?["x-extra"], "value")
    }

    func testAnEmptyValueIsStillSent() async {
        let result = await sent(headers: ["x-extra": ""])
        XCTAssertNil(result.error)
        XCTAssertEqual(result.headers?["x-extra"], "")
    }

    func testAPlainValueIsUntouched() async {
        let result = await sent(headers: ["x-extra": "a b, c"])
        XCTAssertNil(result.error)
        XCTAssertEqual(result.headers?["x-extra"], "a b, c")
    }

    func testALineBreakInsideAValueIsRefusedNamingTheHeaderButNotQuotingTheValue() async {
        let result = await sent(headers: ["x-extra": "first\nsecond"])
        XCTAssertEqual(result.requests, 0, "nothing is sent with a broken header")
        guard case .invalidRequest(let message)? = result.error as? AnthropicError else {
            return XCTFail("expected invalidRequest, got \(String(describing: result.error))")
        }
        XCTAssertTrue(message.contains("x-extra"), message)
        XCTAssertTrue(message.contains("line break"), message)
        XCTAssertFalse(message.contains("first"), "the value may be a secret: \(message)")
    }
}
