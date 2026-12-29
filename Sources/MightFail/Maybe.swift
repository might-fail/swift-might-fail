/// A result and an explicit success flag alongside the error.
///
/// Guard `success` for operations that return `Void`. Read `error` only on failure.
/// On success the error is a placeholder.
public typealias MaybeWithSuccess<T> = (error: Error, result: T?, success: Bool)

/// An error and the result wrapped in an optional.
///
/// Guard the outer optional. If the call succeeded, `error` is a placeholder.
/// A successful optional result can still contain `nil` after you unwrap it.
public typealias Maybe<T> = (error: Error, result: T?)


/// Build the three-value success tuple used by `mightFail`. Its error is a placeholder.
@inlinable
public func maybe<T>(result: T) -> MaybeWithSuccess<T> {
  return (error: NotAnError.shared, result: result, success: true)
}

/// Build the three-value failure tuple used by `mightFail`. Its success flag is false.
@inlinable
public func maybe<T>(error: Error) -> MaybeWithSuccess<T> {
  return (error: error, result: nil, success: false)
}


/// Build the two-value success tuple used by `mightFail`. Its error is a placeholder.
@inlinable
public func maybe<T>(result: T) -> Maybe<T> {
  return (error: NotAnError.shared, result: result)
}

/// Build the two-value failure tuple used by `mightFail`. Its result is nil.
@inlinable
public func maybe<T>(error: Error) -> Maybe<T> {
  return (error: error, result: nil)
}
