## A mock client

The package has a second product, `AnthropicTestSupport`. Add it to your test target:

```swift
.testTarget(name: "MyAppTests", dependencies: [
    .product(name: "AnthropicTestSupport", package: "anthropic-swift"),
])
```

`MockHTTPClient` answers requests from a closure and records them, so no test touches the network or needs a key.

```swift include=Tests/AnthropicTests/Site/SiteSnippetTests.swift#testing
```

The test file imports `Anthropic`, `AnthropicTestSupport` and `XCTest`.

`MockResponses` holds canned response bodies. In 0.12.0 the ones for files do not match what the API documents, so do not take them as proof that a files call works.

## Streams

Set `streamHandler` and feed it a fixture from `SSEFixtures` (`basicMessageStream`, `toolUseStream` or `errorStream`), or your own server-sent events.

```swift include=Tests/AnthropicTests/Site/SiteSnippetTests.swift#testing-stream
```

## Response origin

The SDK refuses a response that came from somewhere other than `baseURL`. A mock reports no origin, which 0.12.0 lets through. To test the check, set one with `MockHTTPClient(responseURL:)`.

## Wrap or replace the transport

Everything goes through the `HTTPClient` protocol. Conform to it to log, add metrics, or use your own networking. This wrapper logs each request and keeps the standard transport underneath:

```swift include=Tests/AnthropicTests/Site/SiteSnippetTests.swift#custom-transport
```

Pass it as `ClientConfiguration(apiKey:httpClient:)`. A wrapper like this one is not retargeted when you change `baseURL`, so give the inner `URLSessionHTTPClient` the same one.

Two rules for a transport of your own:

- Set `url` on every `HTTPResponse` to where it came from.
- Implement `stream(_:validatingResponseFrom:)`, and call `validate` with the response's URL before yielding any bytes.

0.12.0 accepts a client that does neither, but then it cannot check where your responses came from. [1.0 requires both](/limits/#what-10-changes).

If you only need a custom `URLSession`, for certificate pinning or a proxy, pass `URLSessionHTTPClient(session:)`. The SDK keeps your session when `baseURL` changes.
