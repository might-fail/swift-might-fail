# ``MightFail``

Handle errors in a `guard` and keep the success path flat.

## Overview

Unpack two values when you need the result. Guard the result first. Only read the error when the guard fails. On success the error is a placeholder.

```swift
let (error, post) = mightFail { try JSONDecoder().decode(Post.self, from: data) }
guard let post else {
  print("Couldn't read the post. \(error)")
  return
}

show(post)
```

Unpack three values for a success flag when the operation returns `Void`. Pass an array of operations when you want to attempt every one in order.

## Topics

### Essentials

- <doc:GettingStarted>
- <doc:DoTryCatchIsBad>

### Handling failures

- ``mightFail(_:)-90d29``
- ``mightFail(_:)-cq0w``
- ``mightFail(_:)-51klq``
- ``mightFail(_:)-2mkjp``
- ``mightFail(_:)-1rji``
- ``mightFail(_:)-4qoxi``

### Other languages

- <doc:OtherLanguages>
