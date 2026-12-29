# Getting started

Choose the tuple that matches what you need after the guard.

## Overview

### Install and import

Add the package `https://github.com/might-fail/swift-might-fail.git` from 0.3.0 and select the `MightFail` product. See the [package manifest example](https://github.com/might-fail/swift-might-fail#readme) for SwiftPM.

```swift
import MightFail
```

### Handle a value or a side effect

To read a file and save a copy, guard the data first, then guard the success of the write. The following function also needs `import Foundation`.

```swift
func copyContents(from source: URL, to destination: URL) {
  let (readError, data) = mightFail { try Data(contentsOf: source) }
  guard let data else {
    print("Couldn't read \(source.lastPathComponent). \(readError)")
    return
  }

  let (writeError, _, saved) = mightFail { try data.write(to: destination) }
  guard saved else {
    print("Couldn't write \(destination.lastPathComponent). \(writeError)")
    return
  }

  print("Copied \(data.count) bytes")
}
```

Only read the error on failure. The value in that slot is a placeholder when the call succeeds.

### Optional values

When a lookup returns `String?`, the tuple contains a `String??`. The outer optional says whether the call succeeded. Unwrap it before using `??` to supply a missing value.

```swift
func displayName(lookup: @Sendable () async throws -> String?) async {
  let (error, name) = await mightFail(lookup)
  guard let name else {
    print(error)
    return
  }
  print(name ?? "Guest")
}
```

If the lookup succeeds with `nil`, this prints `Guest`. If it throws, the guard handles the actual error. Checking a separate `success` flag leaves the extra optional in place.

### Cancellation and actor isolation

Use `await` for an async operation. A synchronous call still uses plain `mightFail` inside an async function.

A lookup can throw `CancellationError` while the caller’s task is still active. The caller can also cancel while the lookup returns a value. This screen dismisses both cases quietly.

```swift
func showProfile(load: @Sendable () async throws -> String) async {
  let (error, profile) = await mightFail(load)
  guard !Task.isCancelled else { return }
  guard let profile else {
    if error is CancellationError { return }
    print(error)
    return
  }
  print(profile)
}
```

The async overloads take `@Sendable` closures. When you pass a function in, its type needs to satisfy that requirement too. For work that accesses a main-actor screen, mark the closure `{ @MainActor in … }` and return a value that can cross the actor boundary. When you need to preserve the caller's isolation with an ordinary async function parameter, Swift 6.4 also offers `await Result { try await lookup(key) }`.

### Try several operations

Pass a list to attempt every operation in order. Each result includes its own success flag. Here `files` is an array of file URLs and the failures identify which files need attention.

```swift
let results = mightFail(files.map { file in
  { try FileManager.default.removeItem(at: file) }
})

for (file, result) in zip(files, results) where !result.success {
  print("Couldn't delete \(file.lastPathComponent). \(result.error)")
}
```

The async batch runs one operation at a time. Even if one throws `CancellationError`, the next one is still attempted. Use your own loop if cancellation should stop the batch.
