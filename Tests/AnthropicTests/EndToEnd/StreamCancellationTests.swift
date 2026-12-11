#if canImport(Network)
import Foundation
import Network
import XCTest
import Anthropic

/// A server on 127.0.0.1 whose response never ends: it sends the same line over and over, and
/// records when the client closes the connection.
private final class EndlessServer: @unchecked Sendable {
    private let listener: NWListener
    private let queue = DispatchQueue(label: "com.taumatix.anthropic.endless")
    private let first: String
    private let repeated: String
    private let closed = XCTestExpectation(description: "the client closed the connection")

    var clientClosed: XCTestExpectation { closed }

    init(first: String, repeated: String) throws {
        self.first = first
        self.repeated = repeated
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: .any)
        listener = try NWListener(using: parameters, on: .any)
        closed.assertForOverFulfill = false
    }

    func start() async throws -> URL {
        listener.newConnectionHandler = { [weak self] connection in
            guard let self = self else { return }
            connection.start(queue: self.queue)
            connection.receive(minimumIncompleteLength: 1, maximumLength: 1 << 20) { _, _, _, _ in
                let head = "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
                self.send(head + self.first, on: connection)
                self.watch(connection)
            }
        }
        await withCheckedContinuation { (ready: CheckedContinuation<Void, Never>) in
            listener.stateUpdateHandler = { [weak listener] state in
                if case .ready = state {
                    listener?.stateUpdateHandler = nil
                    ready.resume()
                }
            }
            listener.start(queue: queue)
        }
        return URL(string: "http://127.0.0.1:\(listener.port!.rawValue)")!
    }

    func stop() { listener.cancel() }

    private func send(_ text: String, on connection: NWConnection) {
        connection.send(content: Data(text.utf8), completion: .contentProcessed { [weak self] error in
            guard let self = self else { return }
            if error != nil {
                self.closed.fulfill()
                return
            }
            self.queue.asyncAfter(deadline: .now() + 0.02) { self.send(self.repeated, on: connection) }
        })
    }

    private func watch(_ connection: NWConnection) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { [weak self] _, _, isComplete, error in
            if isComplete || error != nil {
                self?.closed.fulfill()
            } else {
                self?.watch(connection)
            }
        }
    }
}

final class StreamCancellationTests: XCTestCase {

    private static let delta = "event: content_block_delta\n"
        + "data: {\"type\":\"content_block_delta\",\"index\":0,\"delta\":{\"type\":\"text_delta\",\"text\":\"a\"}}\n\n"

    private func server(first: String, repeated: String) async throws -> (EndlessServer, AnthropicClient) {
        let server = try EndlessServer(first: first, repeated: repeated)
        let url = try await server.start()
        let client = AnthropicClient(configuration: ClientConfiguration(apiKey: "test-key", baseURL: url, maxRetries: 0))
        return (server, client)
    }

    private let request = MessageRequest(model: .claudeSonnet55, messages: [.user("hi")], maxTokens: 16)

    func testBreakingOutOfAMessageStreamClosesTheConnection() async throws {
        let (server, client) = try await server(first: Self.delta, repeated: Self.delta)
        defer { server.stop() }

        for try await _ in client.messages.stream(request) { break }

        await fulfillment(of: [server.clientClosed], timeout: 5)
    }

    func testBreakingOutOfATextStreamClosesTheConnection() async throws {
        let (server, client) = try await server(first: Self.delta, repeated: Self.delta)
        defer { server.stop() }

        for try await _ in client.messages.stream(request).textStream { break }

        await fulfillment(of: [server.clientClosed], timeout: 5)
    }

    func testBreakingOutOfBatchResultsClosesTheConnection() async throws {
        let line = "{\"custom_id\":\"q\",\"result\":{\"type\":\"canceled\"}}\n"
        let (server, client) = try await server(first: line, repeated: line)
        defer { server.stop() }

        for try await _ in client.batches.results(id: "msgbatch_1") { break }

        await fulfillment(of: [server.clientClosed], timeout: 5)
    }

    func testCancellingTheConsumingTaskClosesTheConnection() async throws {
        let (server, client) = try await server(first: Self.delta, repeated: Self.delta)
        defer { server.stop() }
        let request = self.request
        let started = XCTestExpectation(description: "an event arrived")
        started.assertForOverFulfill = false

        let consumer = Task {
            for try await _ in client.messages.stream(request) { started.fulfill() }
        }
        await fulfillment(of: [started], timeout: 5)
        consumer.cancel()

        await fulfillment(of: [server.clientClosed], timeout: 5)
    }
}
#endif
