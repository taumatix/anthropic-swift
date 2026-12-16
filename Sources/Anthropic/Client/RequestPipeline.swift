import Foundation

/// The request execution pipeline.
///
/// Responsible for:
/// 1. Injecting auth headers (`x-api-key`, `anthropic-version`)
/// 2. Injecting `content-type` and `accept` headers
/// 3. Merging client-level `additionalHeaders`
/// 4. Executing the request through the `HTTPClient` protocol
/// 5. Refusing a response from an origin other than `baseURL`'s (see ``HTTPResponse/url``)
/// 6. Applying retry logic for retryable status codes
/// 7. Throwing `AnthropicError` for non-2xx responses
public final class RequestPipeline: Sendable {
    private let configuration: ClientConfiguration

    public init(configuration: ClientConfiguration) {
        self.configuration = configuration
    }

    // MARK: - Non-Streaming

    /// Sends a request and returns the decoded response body.
    public func send<T: Decodable>(_ request: HTTPRequest) async throws -> T {
        let response = try await sendRaw(request)
        do {
            return try JSONCoding.decoder.decode(T.self, from: response.body)
        } catch let error as DecodingError {
            throw AnthropicError.decodingError(error, rawBody: response.body)
        }
    }

    /// Sends a request and returns the raw `HTTPResponse`.
    public func sendRaw(_ request: HTTPRequest) async throws -> HTTPResponse {
        // Before any client is handed the request: the key is in it. URLSessionHTTPClient checks
        // as well, but a client the caller supplied would otherwise check nothing.
        try BaseURLPolicy.validate(configuration.baseURL, allowsInsecure: configuration.allowsInsecureBaseURL)
        var attempt = 0
        while true {
            let prepared = try prepare(request, isAdmin: isAdminPath(request.path))
            let response = try await configuration.httpClient.send(prepared)

            // Before anything reads the body, including error mapping and retry: a foreign
            // origin's 401 or 429 must not be believed any more than its 200.
            if let refusal = ResponseOrigin.refusal(for: response.url, baseURL: configuration.baseURL) {
                throw refusal
            }

            if response.isSuccess { return response }

            if configuration.retryPolicy.shouldRetry(response: response, attempt: attempt, maxRetries: configuration.maxRetries) {
                let delay = configuration.retryPolicy.delay(for: response, attempt: attempt)
                if delay > 0 {
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                }
                attempt += 1
                continue
            }

            throw AnthropicError.from(response: response)
        }
    }

    // MARK: - Streaming

    /// Returns a stream of raw `Data` chunks for an SSE request.
    public func stream(_ request: HTTPRequest) -> AsyncThrowingStream<Data, Error> {
        do {
            try BaseURLPolicy.validate(configuration.baseURL, allowsInsecure: configuration.allowsInsecureBaseURL)
        } catch {
            return AsyncThrowingStream { $0.finish(throwing: error) }
        }
        let prepared: HTTPRequest
        do {
            prepared = try prepare(request, isAdmin: false)
        } catch {
            return AsyncThrowingStream { $0.finish(throwing: error) }
        }
        let baseURL = configuration.baseURL
        return configuration.httpClient.stream(prepared, validatingResponseFrom: { url in
            if let refusal = ResponseOrigin.refusal(for: url, baseURL: baseURL) {
                throw refusal
            }
        })
    }

    // MARK: - Helpers

    private func prepare(_ request: HTTPRequest, isAdmin: Bool) throws -> HTTPRequest {
        var req = request
        req.baseURL = configuration.baseURL
        // A timeout the service set on the request wins; otherwise the configuration's applies.
        if req.timeout == nil {
            req.timeout = configuration.timeout
        }
        let apiKey = try Self.headerValue(forKey: isAdmin ? (configuration.adminAPIKey ?? configuration.apiKey) : configuration.apiKey)

        var headers: [String: String] = [
            "x-api-key": apiKey,
            "anthropic-version": configuration.anthropicVersion,
            "accept": "application/json",
        ]
        // Only set content-type for requests with a body; multipart sets its own
        if request.body != nil && request.headers["content-type"] == nil {
            headers["content-type"] = "application/json"
        }
        // Merge: request headers take precedence over pipeline defaults
        headers = HeaderBuilder.merge(base: headers, additional: try Self.sanitized(additionalHeaders: configuration.additionalHeaders))
        headers = HeaderBuilder.merge(base: headers, additional: request.headers)
        req.headers = headers
        return req
    }

    /// The key as it goes into `x-api-key`, without the spaces and line breaks around it. A key read
    /// from a file or `$(cat key)` usually ends in a newline, and URLSession on macOS leaves a header
    /// with such a value off the request, so the API answers that the key is missing. A line break
    /// inside the key cannot be repaired by trimming and is refused, as is a key that is only
    /// whitespace. The message never contains the key.
    static func headerValue(forKey key: String) throws -> String {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty && !key.isEmpty {
            throw AnthropicError.invalidRequest("the API key is only whitespace")
        }
        if trimmed.contains(where: { $0.isNewline }) {
            throw AnthropicError.invalidRequest("the API key contains a line break")
        }
        return trimmed
    }

    /// `additionalHeaders` with the whitespace and line breaks around each value removed. URLSession on
    /// macOS leaves a header whose value has a line break in it off the request, silently, so a value
    /// read from a file would never arrive. A line break inside a name or a value cannot be repaired
    /// by trimming and fails the request. The message names the header and never quotes a value,
    /// which may be a secret.
    static func sanitized(additionalHeaders: [String: String]) throws -> [String: String] {
        var result: [String: String] = [:]
        for (name, value) in additionalHeaders {
            let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            let trimmedValue = value.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmedName.contains(where: { $0.isNewline }) {
                throw AnthropicError.invalidRequest("an additional header name contains a line break")
            }
            if trimmedValue.contains(where: { $0.isNewline }) {
                throw AnthropicError.invalidRequest("the additional header \(trimmedName) contains a line break")
            }
            result[trimmedName] = trimmedValue
        }
        return result
    }

    private func isAdminPath(_ path: String) -> Bool {
        path.hasPrefix("/v1/organizations")
    }
}
