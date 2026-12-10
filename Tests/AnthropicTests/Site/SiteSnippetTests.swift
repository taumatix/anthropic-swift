// The code shown on https://anthropic-swift.taumatix.dev. The site pulls the lines between the
// "site:begin" and "site:end" markers from this file, so what is published compiles and runs here.
// Run `sitegen -dir site` after editing a region.

import Anthropic
import AnthropicTestSupport
import Foundation
import XCTest

// site:begin testing
final class WeatherSummaryTests: XCTestCase {
    func testSummaryComesFromTheModel() async throws {
        let mock = MockHTTPClient()
        mock.handler = { request in
            XCTAssertEqual(request.path, "/v1/messages")
            return HTTPResponse(statusCode: 200, body: MockResponses.singleMessage)
        }
        let client = AnthropicClient(
            configuration: ClientConfiguration(apiKey: "test", httpClient: mock)
        )

        let response = try await client.messages.create(
            MessageRequest(model: .claudeSonnet55, messages: [.user("Hi")], maxTokens: 100)
        )

        XCTAssertEqual(response.id, "msg_01XFDUDYJgAACzvnptvVoYEL")
        XCTAssertEqual(mock.recordedRequests.count, 1)
    }
}
// site:end testing

final class StreamingSnippetTests: XCTestCase {
    func testAStreamCanBeTestedWithCannedEvents() async throws {
        // site:begin testing-stream
        let mock = MockHTTPClient()
        mock.streamHandler = { _ in
            SSEFixtures.lineStream(from: SSEFixtures.basicMessageStream)
        }
        let client = AnthropicClient(
            configuration: ClientConfiguration(apiKey: "test", httpClient: mock)
        )

        let response = try await client.messages.stream(
            MessageRequest(model: .claudeSonnet55, messages: [.user("Hi")], maxTokens: 100)
        ).collect()

        XCTAssertEqual(response.textContent, "Hello!")
        // site:end testing-stream
    }
}

// site:begin custom-transport
struct LoggingHTTPClient: HTTPClient {
    private let wrapped = URLSessionHTTPClient()

    func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        let response = try await wrapped.send(request)
        print(request.method, request.path, response.statusCode, response.requestID ?? "-")
        return response  // keeps `url`, which the SDK checks against `baseURL`
    }

    func stream(_ request: HTTPRequest) -> AsyncThrowingStream<Data, Error> {
        wrapped.stream(request)
    }

    func stream(
        _ request: HTTPRequest,
        validatingResponseFrom validate: @escaping @Sendable (URL?) throws -> Void
    ) -> AsyncThrowingStream<Data, Error> {
        print(request.method, request.path, "(stream)")
        return wrapped.stream(request, validatingResponseFrom: validate)
    }
}
// site:end custom-transport

/// Runs each documented function against a mock that answers like the API.
final class SiteSnippetTests: XCTestCase {
    private func client(_ responses: [String]) -> (AnthropicClient, MockHTTPClient) {
        let mock = MockHTTPClient()
        let queue = Queue(responses)
        mock.handler = { _ in HTTPResponse(statusCode: 200, body: Data(queue.next().utf8)) }
        let client = AnthropicClient(configuration: ClientConfiguration(apiKey: "test", httpClient: mock))
        return (client, mock)
    }

    private static func message(_ content: String, stop: String = "end_turn") -> String {
        """
        {"id":"msg_1","type":"message","role":"assistant","model":"claude-sonnet-5-5",
         "content":\(content),"stop_reason":"\(stop)","stop_sequence":null,
         "usage":{"input_tokens":10,"output_tokens":5}}
        """
    }

    private static let text = message(#"[{"type":"text","text":"Paris."}]"#)

    func testConversation() async throws {
        let (client, mock) = client([Self.text, #"{"input_tokens":12}"#])
        try await conversation(client: client)
        XCTAssertEqual(mock.recordedRequests.map(\.path), ["/v1/messages", "/v1/messages/count_tokens"])
    }

    func testStreaming() async throws {
        let mock = MockHTTPClient()
        mock.streamHandler = { _ in SSEFixtures.lineStream(from: SSEFixtures.basicMessageStream) }
        let client = AnthropicClient(configuration: ClientConfiguration(apiKey: "test", httpClient: mock))
        try await streaming(client: client)
        XCTAssertEqual(mock.recordedRequests.count, 3)
    }

    func testToolLoop() async throws {
        let toolUse = Self.message(
            #"[{"type":"tool_use","id":"toolu_1","name":"get_weather","input":{"location":"London"}}]"#,
            stop: "tool_use")
        let (client, mock) = client([toolUse, Self.text])
        let answer = try await weatherAnswer(client: client)
        XCTAssertEqual(answer, "Paris.")
        let second = String(decoding: try XCTUnwrap(mock.recordedRequests.last?.body), as: UTF8.self)
        XCTAssertTrue(second.contains(#""tool_use_id":"toolu_1""#), second)
        XCTAssertTrue(second.contains("14 degrees in London"), second)
    }

    func testImageAndDocument() async throws {
        let (client, mock) = client([Self.text])
        try await describe(png: Data([0x89, 0x50]), client: client)
        let body = String(decoding: try XCTUnwrap(mock.recordedRequests.last?.body), as: UTF8.self)
        XCTAssertTrue(body.contains(#""media_type":"image\/png""#), body)
    }

    func testErrorHandling() async throws {
        let mock = MockHTTPClient()
        mock.handler = { _ in HTTPResponse(statusCode: 400, body: MockResponses.invalidRequestError) }
        let client = AnthropicClient(configuration: ClientConfiguration(apiKey: "test", httpClient: mock))
        await ask(client: client)
        XCTAssertEqual(mock.recordedRequests.count, 1)
    }

    func testBatch() async throws {
        let batch = String(decoding: MockResponses.messageBatch, as: UTF8.self)
            .replacingOccurrences(of: "in_progress", with: "ended")
        let (client, mock) = client([batch])
        let line = #"{"custom_id":"france","result":{"type":"succeeded","message":"#
            + Self.text.replacingOccurrences(of: "\n", with: "") + "}}\n"
        mock.streamHandler = { _ in SSEFixtures.lineStream(from: Data(line.utf8)) }
        try await runBatch(client: client)
        XCTAssertEqual(mock.recordedRequests.map(\.method), ["POST", "GET"])
    }

    func testModels() async throws {
        let (client, _) = client([
            String(decoding: MockResponses.modelsList, as: UTF8.self)
                .replacingOccurrences(of: #""has_more": true"#, with: #""has_more": false"#),
            String(decoding: MockResponses.singleModel, as: UTF8.self),
        ])
        try await showModels(client: client)
    }

    func testSkills() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let directory = root.appendingPathComponent("invoice-parser")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("---\nname: invoice-parser\n---\n".utf8).write(to: directory.appendingPathComponent("SKILL.md"))
        defer { try? FileManager.default.removeItem(at: root) }

        let (client, mock) = client([
            String(decoding: MockResponses.skillObject, as: UTF8.self),
            #"{"data":[],"next_page":null}"#,
            String(decoding: MockResponses.skillDeleted, as: UTF8.self),
        ])
        try await publishSkill(at: directory, client: client)
        XCTAssertEqual(mock.recordedRequests.map(\.method), ["POST", "GET", "DELETE"])
    }

    func testAdmin() async throws {
        let empty = #"{"data":[],"has_more":false,"first_id":null,"last_id":null}"#
        let mock = MockHTTPClient()
        mock.handler = { request in
            XCTAssertEqual(request.headers["x-api-key"], "admin-key")
            return HTTPResponse(statusCode: 200, body: Data(empty.utf8))
        }
        let configuration = ClientConfiguration(apiKey: "key", adminAPIKey: "admin-key", httpClient: mock)
        try await listOrganization(client: AnthropicClient(configuration: configuration))
        XCTAssertEqual(mock.recordedRequests.count, 2)
    }

    func testConfiguration() {
        _ = configuredClients(apiKey: "test", adminKey: "admin")
    }
}

// MARK: - Documented code

private func conversation(client: AnthropicClient) async throws {
    // site:begin conversation
    var history: [MessageParam] = [.user("What is the capital of France?")]

    let response = try await client.messages.create(
        MessageRequest(
            model: .claudeSonnet55,
            messages: history,
            maxTokens: 256,
            system: .text("Answer in one word.")
        )
    )
    print(response.textContent)
    print(response.usage.inputTokens, "in,", response.usage.outputTokens, "out")

    if response.stopReason == .maxTokens {
        print("The answer was cut off at maxTokens.")
    }

    // The API keeps no state: send the whole history with each turn.
    history.append(.assistant(response.textContent))
    history.append(.user("And of Italy?"))

    let count = try await client.messages.countTokens(
        CountTokensRequest(model: .claudeSonnet55, messages: history)
    )
    print("The next turn is", count.inputTokens, "input tokens")
    // site:end conversation
}

private func streaming(client: AnthropicClient) async throws {
    let request = MessageRequest(model: .claudeSonnet55, messages: [.user("Tell me a story.")], maxTokens: 2048)

    // site:begin stream-text
    for try await text in client.messages.stream(request).textStream {
        print(text, terminator: "")
        fflush(stdout)
    }
    // site:end stream-text

    // site:begin stream-collect
    let response = try await client.messages.stream(request).collect()
    guard response.stopReason != nil else {
        print("The stream ended before the model finished.")
        return
    }
    print(response.textContent)
    // site:end stream-collect

    // site:begin stream-events
    for try await event in client.messages.stream(request) {
        switch event {
        case .messageStart(let start):
            print("Model:", start.message.model)
        case .contentBlockDelta(let block):
            if case .textDelta(let text) = block.delta { print(text, terminator: "") }
        case .messageDelta(let delta):
            print("\nStopped:", delta.delta.stopReason?.rawValue ?? "-")
        default:
            break
        }
    }
    // site:end stream-events
}

// site:begin tool-loop
func weatherAnswer(client: AnthropicClient) async throws -> String {
    let weather = Tool(
        name: "get_weather",
        description: "Get the current weather for a location",
        inputSchema: .object(
            properties: ["location": .string(enumValues: nil, description: "City name")],
            required: ["location"]
        )
    )
    var history: [MessageParam] = [.user("What's the weather in London?")]

    while true {
        let response = try await client.messages.create(
            MessageRequest(model: .claudeSonnet55, messages: history, maxTokens: 1024, tools: [weather])
        )
        guard response.stopReason == .toolUse else { return response.textContent }

        var calls: [ContentBlockParam] = []
        var results: [ContentBlockParam] = []
        for block in response.content {
            switch block {
            case .text(let text):
                calls.append(.text(text.text))
            case .toolUse(let call):
                calls.append(.toolUse(id: call.id, name: call.name, input: call.input))
                let city = call.input["location"]?.value as? String ?? "?"
                results.append(.toolResult(
                    toolUseId: call.id,
                    content: [.text("14 degrees in \(city), light rain")],  // your function here
                    isError: nil
                ))
            default:
                break
            }
        }
        history.append(.assistant(calls))
        history.append(.user(results))
    }
}
// site:end tool-loop

private func describe(png: Data, client: AnthropicClient) async throws {
    // site:begin image
    let response = try await client.messages.create(
        MessageRequest(
            model: .claudeSonnet55,
            messages: [
                .user([
                    .image(.base64(mediaType: "image/png", data: png.base64EncodedString())),
                    .document(.text("The invoice number is 4411.")),
                    .text("Does the screenshot show this invoice?"),
                ])
            ],
            maxTokens: 512
        )
    )
    print(response.textContent)
    // site:end image
}

private func ask(client: AnthropicClient) async {
    let request = MessageRequest(model: .claudeSonnet55, messages: [.user("Hi")], maxTokens: 100)
    // site:begin errors
    do {
        let response = try await client.messages.create(request)
        print(response.textContent)
    } catch AnthropicError.authenticationFailed {
        print("The API key was refused (401).")
    } catch AnthropicError.rateLimited(let retryAfter) {
        print("Still rate limited after retries. Retry after:", retryAfter ?? 0, "seconds")
    } catch AnthropicError.apiError(let error) {
        print(error.error.type, error.error.message)  // e.g. invalid_request_error, overloaded_error
    } catch AnthropicError.timeout {
        print("No data arrived within the timeout.")
    } catch AnthropicError.decodingError(let error, let rawBody) {
        print("Unexpected response shape:", error)
        print(String(decoding: rawBody, as: UTF8.self))
    } catch {
        print(error.localizedDescription)
    }
    // site:end errors
}

private func runBatch(client: AnthropicClient) async throws {
    // site:begin batch
    var batch = try await client.batches.create(
        BatchCreateRequest(requests: [
            BatchRequestItem(
                customId: "france",
                params: MessageRequest(
                    model: .claudeSonnet55,
                    messages: [.user("Capital of France?")],
                    maxTokens: 100
                )
            )
        ])
    )

    while batch.processingStatus != .ended {
        try await Task.sleep(for: .seconds(30))
        batch = try await client.batches.get(id: batch.id)
    }

    for try await item in client.batches.results(id: batch.id) {
        switch item.result {
        case .succeeded(let message): print(item.customId, message.textContent)
        case .errored(let error): print(item.customId, error)
        default: print(item.customId, "was canceled or expired")
        }
    }
    // site:end batch
}

private func showModels(client: AnthropicClient) async throws {
    // site:begin models
    for try await model in try await client.models.list() {
        print(model.id, model.displayName)
    }

    let model = try await client.models.get(id: "claude-sonnet-5-5")
    print(model.displayName, model.createdAt)
    // site:end models
}

private func publishSkill(at directory: URL, client: AnthropicClient) async throws {
    // site:begin skills
    let skill = try await client.skills.create(
        files: try SkillFile.directory(at: directory),  // needs a SKILL.md at its root
        displayName: "Invoice parser"
    )
    print(skill.id, skill.displayName, skill.latestVersionId ?? "-")

    for try await skill in try await client.skills.list(source: .custom) {
        print(skill.displayName)
    }

    try await client.skills.delete(id: skill.id)
    // site:end skills
}

private func listOrganization(client: AnthropicClient) async throws {
    // site:begin admin
    for try await workspace in try await client.admin.workspaces.list() {
        print(workspace.id, workspace.name)
    }

    for try await key in try await client.admin.apiKeys.list() {
        print(key.id, key.name, key.status.rawValue)
    }
    // site:end admin
}

private func configuredClients(apiKey: String, adminKey: String) -> [AnthropicClient] {
    // site:begin configuration
    let client = AnthropicClient(
        configuration: ClientConfiguration(
            apiKey: apiKey,
            adminAPIKey: adminKey,
            timeout: 120,
            maxRetries: 4,
            additionalHeaders: ["x-app": "invoices"]
        )
    )
    // site:end configuration

    // site:begin builder
    let tuned = AnthropicClient(
        apiKey: apiKey,
        options: ClientOptions(apiKey: apiKey)
            .adminAPIKey(adminKey)
            .timeout(120)
            .maxRetries(4)
    )
    // site:end builder
    return [client, tuned]
}

private final class Queue: @unchecked Sendable {
    private let lock = NSLock()
    private var responses: [String]

    init(_ responses: [String]) { self.responses = responses }

    /// Responses in order; the last one repeats.
    func next() -> String {
        lock.withLock { responses.count > 1 ? responses.removeFirst() : responses[0] }
    }
}
