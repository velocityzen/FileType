import Bytes

extension Result where Failure == ByteReaderError {
    /// Replaces a failure because of the content of the file with `nil`.
    ///
    /// A part that is damaged, or that takes too much reading, says nothing about the format. The
    /// result is still a failure if the file cannot be read.
    func ignoringDamage<Value>() -> Self where Success == Value? {
        flatMapError { error in
            switch error {
                case .damaged, .readLimitExceeded: .success(nil)
                case .unreadable: .failure(error)
            }
        }
    }
}
