## Configuration

```swift include=Tests/AnthropicTests/Site/SiteSnippetTests.swift#configuration
```

The same settings through the builder:

```swift include=Tests/AnthropicTests/Site/SiteSnippetTests.swift#builder
```

| Setting | Default | Meaning |
|---|---|---|
| `apiKey` | required | Sent as `x-api-key`. |
| `adminAPIKey` | `nil` | Used for `/v1/organizations` paths. Falls back to `apiKey`. |
| `baseURL` | `https://api.anthropic.com` | Where requests go, for a gateway or a test server. |
| `allowsInsecureBaseURL` | `false` | Allows `http` to a host that is not loopback. |
| `anthropicVersion` | `2023-06-01` | The `anthropic-version` header. |
| `timeout` | `600` | Seconds without receiving data before a request fails. A stream that keeps sending is not cut off. |
| `maxRetries` | `2` | Retries after the first attempt. |
| `retryPolicy` | `.default` | Which statuses are retried, and the delay. |
| `additionalHeaders` | `[:]` | Added to every request, for example `anthropic-beta`. |
| `httpClient` | `URLSessionHTTPClient` | The transport. |

## Where your API key can go

- A `baseURL` that is not `https` is refused before anything is sent. `localhost`, names under `.localhost`, `127.0.0.0/8` and `::1` are exempt. `allowsInsecureBaseURL` turns the refusal off, and the key then crosses the network unencrypted.
- The standard transport does not follow a redirect to another scheme, host or port, so another server never receives your key or prompt. You get `httpError` with the redirect's status.
- A response from an origin other than `baseURL`'s is discarded, with `networkError` (`URLError.badServerResponse`). A [custom transport](/testing/#wrap-or-replace-the-transport) has to report the origin for this to work.

If your gateway redirects to another host, set `baseURL` to that host.

## Retries

Non-streaming requests, including `POST`s, are retried on HTTP 429, 500, 502, 503 and 529. The delay starts at 0.5 seconds and doubles, up to 30 seconds. A 429 with a `retry-after` header waits that long instead.

Not retried: network failures, timeouts, `messages.stream` and `batches.results`.

To turn retries off, set `maxRetries` to `0`, or use `RetryPolicy.Strategy.none`. In 0.13.0 and earlier `Strategy.none` does not do that: it retries at once, with no delay.

A response's `x-should-retry` header decides over the status code: `false` stops the retries of a status that would be retried, and `true` retries one that would not. This applies after 0.13.0; before it the header was ignored.

The `Retry-After` header is matched whatever its case after 0.13.0. In 0.13.0 and earlier only `retry-after` was: a proxy that sends `Retry-After` was ignored, the normal backoff applied and `rateLimited` carried `nil`.

## Errors

| `AnthropicError` case | When |
|---|---|
| `authenticationFailed` | HTTP 401. |
| `permissionDenied` | HTTP 403. |
| `rateLimited(retryAfter:)` | HTTP 429, after retries. The body is not kept, so a 429 that names a spend limit looks like any other. |
| `apiError(APIError)` | Any other error status with the API's error body, or an `error` event in a stream. |
| `httpError(statusCode:body:)` | Any other error status without that body, including a refused redirect. |
| `networkError(URLError)` | Connection failure, a refused `baseURL` or response origin, a cancelled request, or a list that repeats a page cursor. |
| `timeout` | No data within `timeout`. |
| `decodingError(_:rawBody:)` | A response the SDK could not decode. |
| `encodingError(EncodingError)` | The request could not be built, including an invalid skill file set. |
| `streamParseError(String)` | A stream event that could not be read. |

An `APIError` has `error.type`, `error.message`, `requestId` and, when the API names the cause, `errorCode` (`error.details.error_code`, for example `image_dimensions_too_large`). The set of codes grows, so handle the ones you know and fall back to `error.type` for the rest.

Three things can reach your `catch` as another type: `CancellationError` when a task is cancelled during a retry delay, `DecodingError` from `batches.results`, and a file-system error from `SkillFile.directory(at:)`.

`apiError` does not carry the HTTP status or the request ID. 401, 403 and 429 do not carry the API's message.

## Pagination

`list` returns a `Page`. Iterating it fetches later pages as needed. In 0.13.0, later pages of models and batches use the server's default page size, whatever `limit` you passed. Skills keeps `limit` and `source`.

## Model constants

A `Model` is a string, so a model newer than the SDK works as a literal: `model: "claude-some-future-model"`. `models.list()` returns what the API serves today.

| Constant | Model ID |
|---|---|
| `.claudeFable52` | `claude-fable-5-2` |
| `.claudeFable51` | `claude-fable-5-1` |
| `.claudeFable5` | `claude-fable-5` |
| `.claudeOpus55` | `claude-opus-5-5` |
| `.claudeOpus5` | `claude-opus-5` |
| `.claudeOpus48`, `.claudeOpus47`, `.claudeOpus46`, `.claudeOpus45` | `claude-opus-4-8` to `claude-opus-4-5` |
| `.claudeSonnet55` | `claude-sonnet-5-5` |
| `.claudeSonnet5` | `claude-sonnet-5` |
| `.claudeSonnet46` | `claude-sonnet-4-6` |
| `.claudeHaiku55` | `claude-haiku-5-5` |
| `.claudeHaiku45` | `claude-haiku-4-5` |
| `.claudeMythos52`, `.claudeMythos51`, `.claudeMythos5` | `claude-mythos-5-2`, `claude-mythos-5-1`, `claude-mythos-5` (invitation only) |

`.claudeSonnet45` and `.claude4Sonnet` send `claude-sonnet-4-5`, which Anthropic retired on 2026-11-30, so a request that names it fails. Move to `.claudeSonnet55`. The Claude 3 constants name retired models and fail at run time. All of these produce deprecation warnings. `.claude4Opus` and `.claude4Haiku` still send 4.5-generation models.
