## What it is for

This library gives a macOS or iOS app, or a Swift command-line tool, typed requests and responses for the Claude API, so you do not write the HTTP, JSON and server-sent-event handling yourself.

It covers Messages (including streaming, tool use and token counting), Message Batches, Models, Skills, Files and part of the Admin API. The latest release is 0.12.0, and its Files calls and some Admin calls [do not work](/limits/#broken-in-0120).

## A conversation

`client` is an `AnthropicClient(apiKey:)`.

```swift include=Tests/AnthropicTests/Site/SiteSnippetTests.swift#conversation
```

To print the reply as it is generated, iterate a stream:

```swift include=Tests/AnthropicTests/Site/SiteSnippetTests.swift#stream-text
```

[Getting started](/getting-started/) takes you from an empty folder to a running program.

## What it does not do

- Version 0.12.0 cannot request extended thinking, prompt caching or structured output.
- It does not run your tools. Your code reads the call and sends the result back, as in [the tool loop](/messages/#tool-use).
- It has no support for Claude on Amazon Bedrock or Google Vertex AI.
- It supports Apple platforms only. Linux is not supported.
- It is pre-1.0, so a minor release may change the API.

[Limits and stability](/limits/) has the full list.
