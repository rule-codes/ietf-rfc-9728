extension IETF.RFC.`9728` {
    @frozen public struct Challenge: Hashable, Sendable {
        public let metadata: IETF.RFC.`3986`.URI
        public let bearer: IETF.RFC.`6750`.Bearer.Challenge

        public init(metadata: IETF.RFC.`3986`.URI, bearer: IETF.RFC.`6750`.Bearer.Challenge = .init()) {
            self.metadata = metadata
            self.bearer = bearer
        }
    }
}

extension IETF.RFC.`9728`.Challenge {
    // swift-linter:disable:next compound identifier
    // REASON: the name of IETF.RFC.`6750`.Bearer.Challenge's own function, which this challenge extends; one name across both standards.
    public func wwwAuthenticateHeaderValue() -> String {
        let parameter = #"resource_metadata="\#(metadata.value)""#
        let rest = bearer.wwwAuthenticateHeaderValue().dropFirst("Bearer".count)
        return "Bearer " + parameter + (rest.isEmpty ? "" : "," + rest)
    }

    public static func parse(from headerValue: String) throws(IETF.RFC.`9728`.Error) -> IETF.RFC.`9728`.Challenge {
        let parsed: IETF.RFC.`6750`.Bearer.Challenge
        do throws(IETF.RFC.`6750`.Bearer.Error) {
            parsed = try .parse(from: headerValue)
        } catch {
            throw .invalidParameter("WWW-Authenticate", reason: "must be a Bearer challenge")
        }
        guard let value = parsed.parameters["resource_metadata"] else {
            throw .missingParameter("resource_metadata")
        }
        var others = parsed.parameters
        others["resource_metadata"] = nil
        let bearer = IETF.RFC.`6750`.Bearer.Challenge(
            realm: parsed.realm,
            scope: parsed.scope,
            error: parsed.error,
            errorDescription: parsed.errorDescription,
            parameters: others
        )
        return .init(metadata: try IETF.RFC.`9728`.Metadata.uri(value, "resource_metadata"), bearer: bearer)
    }
}
