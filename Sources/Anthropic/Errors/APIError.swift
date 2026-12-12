import Foundation

/// The structured error body returned by the Anthropic API on error responses.
///
/// The API returns JSON like:
/// ```json
/// {
///   "type": "error",
///   "error": {
///     "type": "invalid_request_error",
///     "message": "max_tokens: field required"
///   }
/// }
/// ```
public struct APIError: Decodable, Sendable, CustomStringConvertible, Error {
    public let type: String
    public let error: ErrorDetail
    /// The request id the API put beside `error`, for a support ticket. `nil` when the body has none.
    public let requestId: String?

    init(type: String, error: ErrorDetail, requestId: String? = nil) {
        self.type = type
        self.error = error
        self.requestId = requestId
    }

    public struct ErrorDetail: Decodable, Sendable {
        /// The error type string (e.g., `"invalid_request_error"`, `"api_error"`).
        public let type: String
        /// The human-readable error message.
        public let message: String
        /// More about the cause, when the API gives it.
        public let details: Details?

        init(type: String, message: String, details: Details? = nil) {
            self.type = type
            self.message = message
            self.details = details
        }

        /// What the API adds to some errors: `error.details`.
        public struct Details: Decodable, Sendable {
            /// Names one cause of an error type that has several, such as
            /// `"enforced_spend_limit_reached"` for a 429 `rate_limit_error`. The set of codes
            /// grows, so match the ones you handle and fall back to ``ErrorDetail/type`` for the rest.
            public let errorCode: String?
        }
    }

    /// `error.details.error_code`, or `nil` when the error has no code.
    public var errorCode: String? { error.details?.errorCode }

    public var description: String {
        "[\(error.type)] \(error.message)"
    }
}
