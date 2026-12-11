extension IETF.RFC.`9728`.Metadata {
    @frozen public enum Method: String, Hashable, Sendable {
        case header
        case body
        case query
    }
}
