import XCTest
import Anthropic
import AnthropicTestSupport

/// A key read from a file, or from `$(cat key)`, usually ends in a newline. URLSession on macOS
/// does not refuse a header value like that: it leaves the header off, and the API then answers
/// that `x-api-key` is missing, which says nothing about the newline (observed 2026-12-16 against
/// a local socket, not against the API). The key is trimmed where it goes into the header.
final class APIKeyWhitespaceTests: XCTestCase {

    private func sentKeyHeader(
        apiKey: String,
        adminAPIKey: String? = nil,
        admin: Bool = false,
        mutate: ((inout ClientConfiguration) -> Void)? = nil
    ) async -> (header: String?, requests: Int, error: Error?) {
        let mock = MockHTTPClient()
        mock.handler = { _ in
            HTTPResponse(statusCode: 200, body: admin ? MockResponses.workspaceList : MockResponses.singleMessage)
        }
        var configuration = ClientConfiguration(apiKey: apiKey, adminAPIKey: adminAPIKey, httpClient: mock)
        mutate?(&configuration)
        let client = AnthropicClient(configuration: configuration)
        do {
            if admin {
                _ = try await client.admin.workspaces.list()
            } else {
                _ = try await client.messages.create(MessageRequest(model: .claudeSonnet5, messages: [.user("hi")], maxTokens: 8))
            }
            return (mock.recordedRequests.first?.headers["x-api-key"], mock.recordedRequests.count, nil)
        } catch {
            return (mock.recordedRequests.first?.headers["x-api-key"], mock.recordedRequests.count, error)
        }
    }

    func testATrailingNewlineIsNotSent() async {
        let sent = await sentKeyHeader(apiKey: "sk-test\n")
        XCTAssertNil(sent.error)
        XCTAssertEqual(sent.header, "sk-test")
    }

    func testSpacesAndCarriageReturnsAroundTheKeyAreNotSent() async {
        let sent = await sentKeyHeader(apiKey: "  \tsk-test \r\n")
        XCTAssertNil(sent.error)
        XCTAssertEqual(sent.header, "sk-test")
    }

    func testTheAdminKeyIsTrimmedToo() async {
        let sent = await sentKeyHeader(apiKey: "sk-test", adminAPIKey: "sk-admin\n", admin: true)
        XCTAssertNil(sent.error)
        XCTAssertEqual(sent.header, "sk-admin")
    }

    func testAKeyAssignedAfterConstructionIsTrimmedToo() async {
        let sent = await sentKeyHeader(apiKey: "sk-first") { $0.apiKey = "sk-second\n" }
        XCTAssertNil(sent.error)
        XCTAssertEqual(sent.header, "sk-second")
    }

    func testALineBreakInsideTheKeyIsRefusedWithoutSendingOrQuotingIt() async {
        let sent = await sentKeyHeader(apiKey: "sk-first\nsk-second")
        XCTAssertEqual(sent.requests, 0, "nothing is sent with a broken key")
        guard case .invalidRequest(let message)? = sent.error as? AnthropicError else {
            return XCTFail("expected invalidRequest, got \(String(describing: sent.error))")
        }
        XCTAssertTrue(message.contains("line break"), message)
        XCTAssertFalse(message.contains("sk-first"), "the error must not carry the key: \(message)")
        XCTAssertFalse(String(describing: sent.error).contains("sk-second"))
    }

    func testAKeyThatIsOnlyWhitespaceIsRefused() async {
        let sent = await sentKeyHeader(apiKey: " \n")
        XCTAssertEqual(sent.requests, 0)
        guard case .invalidRequest? = sent.error as? AnthropicError else {
            return XCTFail("expected invalidRequest, got \(String(describing: sent.error))")
        }
    }

    // MARK: - Streaming goes through the same key handling

    private func streamedKeyHeader(apiKey: String) async -> (header: String?, requests: Int, error: Error?) {
        let mock = MockHTTPClient()
        mock.streamHandler = { _ in SSEFixtures.lineStream(from: SSEFixtures.basicMessageStream) }
        let client = AnthropicClient(configuration: ClientConfiguration(apiKey: apiKey, maxRetries: 0, httpClient: mock))
        do {
            let stream = client.messages.stream(MessageRequest(model: .claudeSonnet5, messages: [.user("hi")], maxTokens: 8))
            for try await _ in stream {}
            return (mock.recordedRequests.first?.headers["x-api-key"], mock.recordedRequests.count, nil)
        } catch {
            return (mock.recordedRequests.first?.headers["x-api-key"], mock.recordedRequests.count, error)
        }
    }

    func testAStreamedRequestTrimsTheKeyToo() async {
        let sent = await streamedKeyHeader(apiKey: "sk-test\n")
        XCTAssertNil(sent.error)
        XCTAssertEqual(sent.header, "sk-test")
    }

    func testAStreamedRequestWithALineBreakInTheKeyFailsTheStreamAndSendsNothing() async {
        let sent = await streamedKeyHeader(apiKey: "sk-first\nsk-second")
        XCTAssertEqual(sent.requests, 0)
        guard case .invalidRequest(let message)? = sent.error as? AnthropicError else {
            return XCTFail("expected invalidRequest, got \(String(describing: sent.error))")
        }
        XCTAssertFalse(message.contains("sk-first"), message)
    }
}
