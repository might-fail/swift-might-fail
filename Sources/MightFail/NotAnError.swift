/// Placeholder for the error slot of a successful call.
@usableFromInline final class NotAnError: Error, CustomStringConvertible {
    @usableFromInline static let shared = NotAnError()
    @usableFromInline let description = """
    This is not an error, always check the result value in a guard statement before checking the error value!
    let (error, result) = mightFail { try someFunc() }
    guard let result else {
      // handle error, for example
      switch error {
      }
      return 
    }
    // use the result
    """
    private init() {}
}
