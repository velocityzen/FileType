import Bytes

extension Result where Failure == ByteReaderError {
    /// Returns this result, with `nil` in place of a failure that the content of the file causes.
    ///
    /// If a part of a file is damaged or needs too many reads, a check cannot recognize the type.
    /// That is not an error. If the system cannot read the file, the result is still a failure.
    func ignoringDamage<Value>() -> Self where Success == Value? {
        flatMapError { error in
            switch error {
                case .damaged, .readLimitExceeded: .success(nil)
                case .unreadable: .failure(error)
            }
        }
    }
}
