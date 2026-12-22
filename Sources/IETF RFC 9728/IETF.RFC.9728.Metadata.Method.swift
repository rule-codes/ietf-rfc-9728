extension IETF.RFC.`9728`.Metadata {
    @frozen public enum Method: String, Hashable {
        case header
        case body
        case query
    }
}
