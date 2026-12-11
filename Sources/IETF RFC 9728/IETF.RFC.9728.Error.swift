extension IETF.RFC.`9728` {
    @frozen public enum Error: Swift::Error, Sendable, Equatable {
        case invalidJSON(IETF.RFC.`8259`.Error)
        case notAnObject
        case missingParameter(String)
        case invalidParameter(String, reason: String)
    }
}
