extension IETF.RFC.`9728` {
    // UNFROZEN: new parse and validation failures add cases
    public enum Error: Swift::Error, Sendable, Equatable {
        case invalidJSON(IETF.RFC.`8259`.Error)
        case notAnObject
        case missingParameter(String)
        case invalidParameter(String, reason: String)
    }
}
