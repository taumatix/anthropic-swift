This page describes 0.12.0, the latest release.

## Broken in 0.12.0

These were found by comparing the code with Anthropic's API reference. They have not been run against the live API.

| Call | What happens |
|---|---|
| `files.upload`, `files.get`, `files.list` | Throws `decodingError`. An upload has already stored the file by then. |
| `files.delete` | Throws `decodingError` after the file is deleted. |
| `admin.invites.delete` | Throws `decodingError` after the invite is deleted. |
| `admin.members` | Calls `/v1/organizations/members`. The reference has `/v1/organizations/users`. |

`files.download` is not affected. Fixes for all of these are on the main branch and are not yet released.

Also in 0.12.0, `Anthropic.version` returns `"0.8.0"`.

## Missing in 0.12.0

- Requesting extended thinking, prompt caching, structured output, effort or a service tier. `MessageRequest` has no field for them, and there is no way to add arbitrary body fields short of a custom transport.
- Server tools such as web search. `Tool` describes only tools your code runs.
- Skill versions.
- Claude on Amazon Bedrock or Google Vertex AI.
- Linux.

Thinking blocks in a non-streaming reply are decoded, but you cannot send them back in a later turn.

## Behaviour to plan around

- Leaving a stream early does not close the connection, and a stream cut short can end without an error. See [Streaming](/messages/#streaming).
- Streams are not retried, and `RetryPolicy.Strategy.none` still retries. See [Retries](/reference/#retries).

## How it is tested

The tests run against a mock client and a local HTTP server. They do not call `api.anthropic.com`, so a request the API would reject, or a response whose shape has changed, can pass them. The repository has live tests you can run with your own key:

```sh
ANTHROPIC_API_KEY=sk-ant-... swift test --filter Live
```

[UPSTREAM.md](https://github.com/taumatix/anthropic-swift/blob/main/UPSTREAM.md) records the API version and documentation the library was checked against, with dates.

## Versions

The library is in beta. Before 1.0, a minor release may change the API. `from: "0.12.0"` accepts later 0.x releases and not 1.0; use `exact: "0.12.0"` to stay on this one. The [changelog](https://github.com/taumatix/anthropic-swift/blob/main/CHANGELOG.md) lists each change.

## What 1.0 changes

1.0 is not yet released. It will:

- Refuse a response whose `HTTPClient` reports no URL, and require `stream(_:validatingResponseFrom:)`. This affects custom transports.
- Add `AnthropicError.invalidRequest` and `BatchResultOutcome.unknown`, which an exhaustive `switch` has to handle.
- Remove the deprecated Skills and Files list calls, `skills.create(_:)`, `Skill.name` and `FileObject.purpose`.

[MIGRATION.md](https://github.com/taumatix/anthropic-swift/blob/main/MIGRATION.md) has the replacements.

## Licence

0.12.0 and earlier releases are under the MIT licence. The main branch, and releases from it, are Apache-2.0.
