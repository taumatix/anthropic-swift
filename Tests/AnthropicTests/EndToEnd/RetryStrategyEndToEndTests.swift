#if canImport(Network)
import XCTest
import Anthropic
import AnthropicTestSupport

/// How many times a failing request is sent, as a real socket counts it.
final class RetryStrategyEndToEndTests: XCTestCase {

    private var server: LoopbackHTTPServer!

    override func tearDown() {
        server?.stop()
        server = nil
        super.tearDown()
    }

    private func requestsSent(policy: RetryPolicy, maxRetries: Int) async throws -> Int {
        let server = try LoopbackHTTPServer { _ in
            .json(500, Data(#"{"type":"error","error":{"type":"api_error","message":"down"}}"#.utf8))
        }
        self.server = server
        let baseURL = try await server.start()
        let client = AnthropicClient(
            apiKey: "test-key",
            options: ClientOptions(apiKey: "test-key").baseURL(baseURL).maxRetries(maxRetries).retryPolicy(policy))
        do {
            _ = try await client.messages.create(MessageRequest(
                model: .claudeSonnet55, messages: [.user("hi")], maxTokens: 16))
            XCTFail("a 500 must fail")
        } catch {}
        return server.receivedRequests.count
    }

    /// `Strategy.none` is documented as "No retries are performed", and with the default `maxRetries` a
    /// 500 was requested four times.
    func testNoStrategyMeansOneRequest() async throws {
        let count = try await requestsSent(
            policy: RetryPolicy(strategy: .none, retryableStatusCodes: [500]), maxRetries: 3)
        XCTAssertEqual(count, 1)
    }

    func testBackoffStillRetriesUpToMaxRetries() async throws {
        let count = try await requestsSent(
            policy: RetryPolicy(
                strategy: .exponentialBackoff(base: 0.01, multiplier: 1, maxDelay: 0.01),
                retryableStatusCodes: [500]),
            maxRetries: 2)
        XCTAssertEqual(count, 3, "the first request and two retries")
    }
}
#endif
