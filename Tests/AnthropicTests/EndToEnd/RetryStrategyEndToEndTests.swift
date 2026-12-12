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

    /// A proxy that capitalises header names sent `Retry-After`, which was ignored: `retry-after` only
    /// was honoured, so `rateLimited` carried nil.
    func testRetryAfterIsReadWhateverItsCase() async throws {
        for name in ["Retry-After", "retry-after", "RETRY-AFTER"] {
            let server = try LoopbackHTTPServer { _ in
                LoopbackHTTPServer.Response(
                    status: 429, headers: [name: "7"],
                    body: Data(#"{"type":"error","error":{"type":"rate_limit_error","message":"slow down"}}"#.utf8))
            }
            self.server = server
            let baseURL = try await server.start()
            let client = AnthropicClient(
                apiKey: "test-key",
                options: ClientOptions(apiKey: "test-key").baseURL(baseURL).maxRetries(0))
            do {
                _ = try await client.messages.create(MessageRequest(
                    model: .claudeSonnet55, messages: [.user("hi")], maxTokens: 16))
                XCTFail("a 429 must fail")
            } catch AnthropicError.rateLimited(let retryAfter) {
                XCTAssertEqual(retryAfter, 7, "header \(name)")
            }
            server.stop()
        }
    }

    private func requestsSent(status: Int, shouldRetry: String?, maxRetries: Int) async throws -> Int {
        let server = try LoopbackHTTPServer { _ in
            LoopbackHTTPServer.Response(
                status: status, headers: shouldRetry.map { ["X-Should-Retry": $0] } ?? [:],
                body: Data(#"{"type":"error","error":{"type":"api_error","message":"no"}}"#.utf8))
        }
        self.server = server
        let baseURL = try await server.start()
        let client = AnthropicClient(
            apiKey: "test-key",
            options: ClientOptions(apiKey: "test-key").baseURL(baseURL).maxRetries(maxRetries)
                .retryPolicy(RetryPolicy(
                    strategy: .exponentialBackoff(base: 0.01, multiplier: 1, maxDelay: 0.01),
                    retryableStatusCodes: [500])))
        do {
            _ = try await client.messages.create(MessageRequest(
                model: .claudeSonnet55, messages: [.user("hi")], maxTokens: 16))
            XCTFail("an error status must fail")
        } catch {}
        let count = server.receivedRequests.count
        server.stop()
        return count
    }

    /// The API says whether a failed request is worth sending again, in `x-should-retry`, and the
    /// official SDKs obey it over the status code (claude-sdk-python v2.17.0 carries the same rule for
    /// a dropped body). `false` stops the retries of a status that would be retried, `true` retries one
    /// that would not, and without the header the status decides.
    func testTheServerSaysWhetherToRetry() async throws {
        let stopped = try await requestsSent(status: 500, shouldRetry: "false", maxRetries: 3)
        XCTAssertEqual(stopped, 1, "x-should-retry: false on a 500")
        let forced = try await requestsSent(status: 400, shouldRetry: "true", maxRetries: 2)
        XCTAssertEqual(forced, 3, "x-should-retry: true on a 400")
        let silent = try await requestsSent(status: 500, shouldRetry: nil, maxRetries: 2)
        XCTAssertEqual(silent, 3, "no header: the status decides")
        let silent400 = try await requestsSent(status: 400, shouldRetry: nil, maxRetries: 2)
        XCTAssertEqual(silent400, 1)
    }
}
#endif
