import XCTest
@testable import Anthropic
import AnthropicTestSupport

final class ErrorMappingTests: XCTestCase {

    func testHTTP401MapsToAuthenticationFailed() throws {
        let response = HTTPResponse(statusCode: 401, body: MockResponses.authError)
        let error = AnthropicError.from(response: response)
        if case .authenticationFailed = error { /* pass */ } else {
            XCTFail("Expected .authenticationFailed, got \(error)")
        }
    }

    func testHTTP403MapsToPermissionDenied() throws {
        let response = HTTPResponse(statusCode: 403, body: Data())
        let error = AnthropicError.from(response: response)
        if case .permissionDenied = error { /* pass */ } else {
            XCTFail("Expected .permissionDenied, got \(error)")
        }
    }

    func testHTTP429WithRetryAfterHeader() throws {
        let response = HTTPResponse(
            statusCode: 429,
            headers: ["retry-after": "10"],
            body: MockResponses.rateLimitError
        )
        let error = AnthropicError.from(response: response)
        if case .rateLimited(let retryAfter) = error {
            XCTAssertEqual(retryAfter, 10.0)
        } else {
            XCTFail("Expected .rateLimited, got \(error)")
        }
    }

    func testHTTP429WithoutRetryAfterHeader() throws {
        let response = HTTPResponse(statusCode: 429, body: MockResponses.rateLimitError)
        let error = AnthropicError.from(response: response)
        if case .rateLimited(let retryAfter) = error {
            XCTAssertNil(retryAfter)
        } else {
            XCTFail("Expected .rateLimited, got \(error)")
        }
    }

    func testHTTP400WithParsableBodyMapsToAPIError() throws {
        let response = HTTPResponse(statusCode: 400, body: MockResponses.invalidRequestError)
        let error = AnthropicError.from(response: response)
        if case .apiError(let apiError) = error {
            XCTAssertEqual(apiError.error.type, "invalid_request_error")
        } else {
            XCTFail("Expected .apiError, got \(error)")
        }
    }

    /// The API names the cause of some errors in `error.details.error_code`, and puts the request id
    /// beside `error`. Both used to be dropped, so a spend-limit refusal read like any other.
    func testAnErrorBodyKeepsItsCodeAndRequestID() throws {
        let body = Data("""
        {"type":"error","error":{"type":"invalid_request_error","message":"too large",
        "details":{"error_code":"image_dimensions_too_large"}},"request_id":"req_011CSHoEeqs5C35K2UUqR7Fy"}
        """.utf8)
        let error = AnthropicError.from(response: HTTPResponse(statusCode: 400, body: body))
        guard case .apiError(let apiError) = error else { return XCTFail("Expected .apiError, got \(error)") }
        XCTAssertEqual(apiError.error.details?.errorCode, "image_dimensions_too_large")
        XCTAssertEqual(apiError.errorCode, "image_dimensions_too_large")
        XCTAssertEqual(apiError.requestId, "req_011CSHoEeqs5C35K2UUqR7Fy")
    }

    func testAnErrorBodyWithoutDetailsStillDecodes() throws {
        let response = HTTPResponse(statusCode: 400, body: MockResponses.invalidRequestError)
        guard case .apiError(let apiError) = AnthropicError.from(response: response) else {
            return XCTFail("Expected .apiError")
        }
        XCTAssertNil(apiError.errorCode)
        XCTAssertNil(apiError.error.details)
    }

    func testAnErrorEventInAStreamKeepsItsCode() throws {
        let json = Data("""
        {"type":"error","error":{"type":"overloaded_error","message":"busy","details":{"error_code":"x_code"}}}
        """.utf8)
        let event = try JSONCoding.decoder.decode(StreamErrorEvent.self, from: json)
        XCTAssertEqual(event.error.details?.errorCode, "x_code")
    }

    func testHTTP400WithUnparsableBodyMapsToHTTPError() throws {
        let response = HTTPResponse(statusCode: 400, body: Data("not json".utf8))
        let error = AnthropicError.from(response: response)
        if case .httpError(let code, _) = error {
            XCTAssertEqual(code, 400)
        } else {
            XCTFail("Expected .httpError, got \(error)")
        }
    }

    func testRetryAfterHeader() {
        let response = HTTPResponse(statusCode: 200, headers: ["retry-after": "30"], body: Data())
        XCTAssertEqual(response.retryAfter, 30.0)
    }

    func testRequestIDHeader() {
        let response = HTTPResponse(statusCode: 200, headers: ["request-id": "req_123"], body: Data())
        XCTAssertEqual(response.requestID, "req_123")
    }
}

final class HeaderCaseTests: XCTestCase {
    func testResponseHeadersAreReadWithoutRegardToCase() {
        for name in ["Retry-After", "RETRY-AFTER", "retry-after"] {
            XCTAssertEqual(HTTPResponse(statusCode: 429, headers: [name: "12"]).retryAfter, 12, name)
        }
        for name in ["Request-Id", "REQUEST-ID", "request-id"] {
            XCTAssertEqual(HTTPResponse(statusCode: 500, headers: [name: "req_1"]).requestID, "req_1", name)
        }
        XCTAssertNil(HTTPResponse(statusCode: 429).retryAfter)
    }
}
