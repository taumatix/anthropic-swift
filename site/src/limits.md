This page describes 0.13.0, the latest release.

## Not checked against the live API

The request and response shapes for Files, Skill versions, the Admin API and the newer `MessageRequest` fields come from Anthropic's API reference. The tests run against a mock client and a local HTTP server and do not call `api.anthropic.com`, so a request the API would reject, or a response whose shape has changed, can pass them. The repository has live tests you can run with your own key:

```sh
ANTHROPIC_API_KEY=sk-ant-... swift test --filter Live
```

[UPSTREAM.md](https://github.com/taumatix/anthropic-swift/blob/main/UPSTREAM.md) records the API version and documentation the library was checked against, with dates.

## Missing

- Server tools such as web search. `Tool` describes only tools your code runs.
- `cache_control` on individual content or system blocks. It can be set on the request and on a tool.
- Claude on Amazon Bedrock or Google Vertex AI.
- Linux.

Thinking blocks in a non-streaming reply are decoded, but you cannot send them back in a later turn.

## Behaviour to plan around

- Leaving a stream early does not close the connection (fixed on the main branch, not yet released), and a stream cut short can end without an error. See [Streaming](/messages/#streaming).
- Streams are not retried, and `RetryPolicy.Strategy.none` still retries (fixed on the main branch, not yet released). See [Retries](/reference/#retries).

## Upgrading from 0.12.0

In 0.12.0, `files.upload`, `get`, `list` and `delete` and `admin.invites.delete` throw `decodingError`, and `admin.members` calls a path the API does not have.

Calls written for 0.12.0 compile unchanged. Code that stores an Admin `list` method, `files.upload` or a request initializer as a function value needs updating, because they gained parameters with defaults.

## Versions

The library is in beta. Before 1.0, a minor release may change the API. `from: "0.13.0"` accepts later 0.x releases and not 1.0; use `exact: "0.13.0"` to stay on this one. The [changelog](https://github.com/taumatix/anthropic-swift/blob/main/CHANGELOG.md) lists each change.

## What 1.0 changes

1.0 is not yet released. It will:

- Refuse a response whose `HTTPClient` reports no URL, and require `stream(_:validatingResponseFrom:)`. This affects custom transports.
- Add `AnthropicError.invalidRequest` and `BatchResultOutcome.unknown`, which an exhaustive `switch` has to handle.
- Remove the deprecated Skills and Files list calls, `skills.create(_:)`, `Skill.name` and `FileObject.purpose`.

[MIGRATION.md](https://github.com/taumatix/anthropic-swift/blob/main/MIGRATION.md) has the replacements.

## Licence

0.13.0 is Apache-2.0. 0.12.0 and earlier releases are under the MIT licence.
