internal import Byte

extension IETF.RFC.`9728` {
    // UNFROZEN: holds a subset of the RFC 9728 metadata parameters; more will be added
    public struct Metadata: Hashable, Sendable {
        public let resource: IETF.RFC.`3986`.URI
        public let authorizationServers: [IETF.RFC.`3986`.URI]
        public let scopes: [String]
        public let bearerMethods: [Method]
        public let name: String?

        public init(
            resource: IETF.RFC.`3986`.URI,
            authorizationServers: [IETF.RFC.`3986`.URI] = [],
            scopes: [String] = [],
            bearerMethods: [Method] = [],
            name: String? = nil
        ) throws(IETF.RFC.`9728`.Error) {
            let scheme = resource.scheme?.value.lowercased()
            guard scheme == "https" else {
                throw .invalidParameter("resource", reason: "must be an absolute https URI")
            }
            guard resource.fragment == nil else {
                throw .invalidParameter("resource", reason: "must not include a fragment")
            }
            self.resource = resource
            self.authorizationServers = authorizationServers
            self.scopes = scopes
            self.bearerMethods = bearerMethods
            self.name = name
        }
    }
}

extension IETF.RFC.`9728`.Metadata {
    public var json: IETF.RFC.`8259`.Object {
        var object: IETF.RFC.`8259`.Object = ["resource": .string(resource.value)]
        if !authorizationServers.isEmpty {
            object["authorization_servers"] = .array(.init(authorizationServers.map { .string($0.value) }))
        }
        if !scopes.isEmpty {
            object["scopes_supported"] = .array(.init(scopes.map { .string($0) }))
        }
        if !bearerMethods.isEmpty {
            object["bearer_methods_supported"] = .array(.init(bearerMethods.map { method in .string(method.rawValue) }))
        }
        if let name {
            object["resource_name"] = .string(name)
        }
        return object
    }

    public func encoded() -> [UInt8] {
        IETF.RFC.`8259`.Encode.encode(.object(json))
    }

    public init(json object: IETF.RFC.`8259`.Object) throws(IETF.RFC.`9728`.Error) {
        guard let text = try Self.string(object, "resource") else { throw .missingParameter("resource") }
        try self.init(
            resource: Self.uri(text, "resource"),
            authorizationServers: Self.strings(object, "authorization_servers").map { text throws(IETF.RFC.`9728`.Error) in
                try Self.uri(text, "authorization_servers")
            },
            scopes: Self.strings(object, "scopes_supported"),
            bearerMethods: Self.strings(object, "bearer_methods_supported").map { text throws(IETF.RFC.`9728`.Error) in
                guard let method = Method(rawValue: text) else {
                    throw .invalidParameter("bearer_methods_supported", reason: "\(text) is not header, body or query")
                }
                return method
            },
            name: Self.string(object, "resource_name")
        )
    }

    public init(decoding bytes: some Swift::Sequence<UInt8>) throws(IETF.RFC.`9728`.Error) {
        let value: IETF.RFC.`8259`.Value
        do throws(IETF.RFC.`8259`.Error) {
            value = try IETF.RFC.`8259`.Decode.parse(bytes.map { Byte(bitPattern: $0) })
        } catch {
            throw .invalidJSON(error)
        }
        guard let object = value.object else { throw .notAnObject }
        try self.init(json: object)
    }

    static func uri(_ text: String, _ name: String) throws(IETF.RFC.`9728`.Error) -> IETF.RFC.`3986`.URI {
        do throws(IETF.RFC.`3986`.Error) {
            return try IETF.RFC.`3986`.URI(text)
        } catch {
            throw .invalidParameter(name, reason: "must be a URI")
        }
    }

    static func string(_ object: IETF.RFC.`8259`.Object, _ name: String) throws(IETF.RFC.`9728`.Error) -> String? {
        guard let value = object[name], !value.isNull else { return nil }
        guard let string = value.string else { throw .invalidParameter(name, reason: "must be a JSON string") }
        return string
    }

    static func strings(_ object: IETF.RFC.`8259`.Object, _ name: String) throws(IETF.RFC.`9728`.Error) -> [String] {
        guard let value = object[name], !value.isNull else { return [] }
        guard let array = value.array else { throw .invalidParameter(name, reason: "must be a JSON array of strings") }
        return try array.map { element throws(IETF.RFC.`9728`.Error) in
            guard let string = element.string else { throw .invalidParameter(name, reason: "must be a JSON array of strings") }
            return string
        }
    }
}

extension IETF.RFC.`9728`.Metadata {
    public static let suffix = "/.well-known/oauth-protected-resource"

    public var location: IETF.RFC.`3986`.URI {
        get throws(IETF.RFC.`9728`.Error) { try Self.location(of: resource) }
    }

    public static func location(of resource: IETF.RFC.`3986`.URI) throws(IETF.RFC.`9728`.Error) -> IETF.RFC.`3986`.URI {
        let text = resource.value
        var scan = text.startIndex
        var afterSchemeStart: String.Index?
        while let colon = text[scan...].firstIndex(of: ":") {
            let slashes = text.index(after: colon)
            if slashes < text.endIndex, text[slashes] == "/" {
                let second = text.index(after: slashes)
                if second < text.endIndex, text[second] == "/" {
                    afterSchemeStart = text.index(after: second)
                    break
                }
            }
            scan = text.index(after: colon)
        }
        guard let afterSchemeStart else {
            throw .invalidParameter("resource", reason: "must be an absolute https URI")
        }
        let afterScheme = text[afterSchemeStart...]
        let end = afterScheme.firstIndex { $0 == "/" || $0 == "?" } ?? text.endIndex
        var rest = String(text[end...])
        if rest == "/" { rest = "" }
        return try uri(String(text[..<end]) + suffix + rest, "resource")
    }
}
