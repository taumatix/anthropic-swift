The examples assume `import Anthropic` and a `client` made with `AnthropicClient(apiKey:)`.

## Conversations

`messages.create` sends one request and returns the whole reply. `textContent` joins its text blocks, and `stopReason` says why the model stopped. `countTokens` returns the input size of a request without running the model.

```swift include=Tests/AnthropicTests/Site/SiteSnippetTests.swift#conversation
```

`MessageRequest` also takes `tools`, `toolChoice`, `metadata`, `stopSequences`, `temperature`, `topK` and `topP`. The initialiser expects its arguments in that order, after `system`.

## Streaming

`messages.stream` returns an `AsyncSequence`. The request is sent when you start iterating. For the text alone:

```swift include=Tests/AnthropicTests/Site/SiteSnippetTests.swift#stream-text
```

To stream the request but handle one finished `MessageResponse`:

```swift include=Tests/AnthropicTests/Site/SiteSnippetTests.swift#stream-collect
```

For everything else, switch over the events:

```swift include=Tests/AnthropicTests/Site/SiteSnippetTests.swift#stream-events
```

Four things to know before relying on it:

- If the connection closes cleanly before the model finishes, no error is thrown. A `nil` `stopReason` is how you tell.
- `collect()` keeps text and tool-use blocks. It drops thinking blocks and block types the SDK does not know.
- In 0.13.0, leaving the loop early, or cancelling the task, does not close the connection: the SDK keeps reading until the reply ends, so set `maxTokens` to what you can afford. The main branch closes it; that is not yet released.
- Streams are never [retried](/reference/#retries).

An `error` event inside the stream is thrown as `AnthropicError.apiError`.

## Tool use

Describe each tool with a JSON schema. When the model wants one, `stopReason` is `.toolUse` and the reply holds one or more `toolUse` blocks. Send back the assistant turn you received, followed by a user turn with one `toolResult` for each call.

```swift include=Tests/AnthropicTests/Site/SiteSnippetTests.swift#tool-loop
```

Details that the types do not tell you:

- Tool input arrives as `[String: AnyJSONValue]`. Read `.value` and cast it. Every JSON number is a `Double`, so `as? Int` returns `nil`. To send one back, `AnyJSONValue` takes strings, numbers, booleans, `NSNull` and arrays and dictionaries of them. Up to 0.13.0 an array or dictionary of anything but `AnyJSONValue` was sent as `null`; after it, a value that is not JSON throws.
- To describe a string property, write `.string(enumValues: nil, description:)`. `.string()` and `.string(enum:)` give no description.
- To forbid tools, write `toolChoice: .disabled` (after 0.13.0), or `toolChoice: ToolChoice.none` on any version. A bare `.none` means "no value" to Swift, and nothing is sent.
- The loop above has no limit. Add one before using it with tools that cost money or change things.

## Images and documents

A user turn can be a list of blocks. Images take `.base64`, `.url` or `.file(id:)`. Documents take those and `.text`.

```swift include=Tests/AnthropicTests/Site/SiteSnippetTests.swift#image
```

## Handling errors

```swift include=Tests/AnthropicTests/Site/SiteSnippetTests.swift#errors
```

Keep the final `catch`: [not every error is an `AnthropicError`](/reference/#errors).
