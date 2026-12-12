import Foundation

/// A value-type representation of an HTTP response.
public struct HTTPResponse: Sendable {
    /// HTTP status code.
    public let statusCode: Int
    /// Response headers.
    public let headers: [String: String]
    /// Response body data.
    public let body: Data
    /// The URL the response actually came from, after any redirects.
    ///
    /// `RequestPipeline` refuses a response whose origin (scheme, host, port) differs from the
    /// configured `baseURL`'s, and one that carries no `url` at all: a client that cannot say where
    /// a response came from cannot show it came from the API.
    public let url: URL?

    public init(statusCode: Int, headers: [String: String] = [:], body: Data = Data(), url: URL? = nil) {
        self.statusCode = statusCode
        self.headers = headers
        self.body = body
        self.url = url
    }

    /// Returns `true` if the status code is in the 2xx range.
    public var isSuccess: Bool {
        (200..<300).contains(statusCode)
    }

    /// The value of the `request-id` header returned by the Anthropic API.
    public var requestID: String? {
        header("request-id")
    }

    /// The value of the `Retry-After` header, parsed as a `TimeInterval`.
    public var retryAfter: TimeInterval? {
        header("retry-after").flatMap { Double($0) }
    }

    /// The value of a header, whatever the case of its name: HTTP names are case-insensitive, and a
    /// proxy may send `Retry-After` where the API sends `retry-after`.
    private func header(_ name: String) -> String? {
        if let exact = headers[name] { return exact }
        return headers.first { $0.key.caseInsensitiveCompare(name) == .orderedSame }?.value
    }
}
