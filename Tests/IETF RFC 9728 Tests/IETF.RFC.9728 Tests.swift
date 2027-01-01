import Byte
import IETF_RFC_9728
import Testing

@Suite
struct `IETF.RFC.9728 Tests` {
    static func uri(_ string: String) throws(IETF.RFC.`3986`.Error) -> IETF.RFC.`3986`.URI {
        try IETF.RFC.`3986`.URI(string)
    }

    static func text(_ bytes: [Byte]) -> String {
        String(decoding: bytes, as: UTF8.self)
    }
}

extension `IETF.RFC.9728 Tests` {
    @Test
    func `3.2 metadata is written in the RFC's member order`() throws {
        let metadata = try IETF.RFC.`9728`.Metadata(
            resource: Self.uri("https://resource.example.com/tools"),
            authorizationServers: [Self.uri("https://as1.example.com")],
            scopes: ["profile"],
            bearerMethods: [.header],
            name: "Example"
        )
        #expect(
            Self.text(metadata.encoded())
                == #"{"resource":"https://resource.example.com/tools","authorization_servers":["https://as1.example.com"],"scopes_supported":["profile"],"bearer_methods_supported":["header"],"resource_name":"Example"}"#
        )
    }

    @Test
    func `3.1 metadata names the well known location of its resource`() throws {
        let metadata = try IETF.RFC.`9728`.Metadata(resource: Self.uri("https://resource.example.com/tools"))
        #expect(try metadata.location == Self.uri("https://resource.example.com/.well-known/oauth-protected-resource/tools"))
    }

    @Test
    func `3.2 metadata reads back to an equal value`() throws {
        let metadata = try IETF.RFC.`9728`.Metadata(
            resource: Self.uri("https://resource.example.com"),
            authorizationServers: [Self.uri("https://as1.example.com"), Self.uri("https://as2.example.net")],
            scopes: ["profile", "email"],
            bearerMethods: [.header, .body],
            name: "Example"
        )
        #expect(try IETF.RFC.`9728`.Metadata(decoding: metadata.encoded()) == metadata)
    }

    @Test
    func `3.2 metadata without resource is refused`() {
        #expect(throws: IETF.RFC.`9728`.Error.missingParameter("resource")) {
            try IETF.RFC.`9728`.Metadata(decoding: Array(utf8: #"{"authorization_servers":[]}"#))
        }
    }

    @Test
    func `3.2 an unknown bearer method is refused`() {
        #expect(throws: IETF.RFC.`9728`.Error.self) {
            try IETF.RFC.`9728`.Metadata(decoding: Array(utf8: #"{"resource":"https://r.example","bearer_methods_supported":["cookie"]}"#))
        }
    }

    @Test
    func `1.2 an http resource is refused and an https one is read`() throws {
        #expect(throws: IETF.RFC.`9728`.Error.self) {
            try IETF.RFC.`9728`.Metadata(resource: Self.uri("http://resource.example.com"))
        }
        #expect(throws: IETF.RFC.`9728`.Error.self) {
            try IETF.RFC.`9728`.Metadata(decoding: Array(utf8: #"{"resource":"http://r.example"}"#))
        }
        let metadata = try IETF.RFC.`9728`.Metadata(decoding: Array(utf8: #"{"resource":"https://r.example"}"#))
        #expect(metadata.resource.value == "https://r.example")
    }

    @Test
    func `3.1 the well-known suffix goes between the host and the path`() throws {
        #expect(
            try IETF.RFC.`9728`.Metadata.location(of: Self.uri("https://resource.example.com/resource1")).value
                == "https://resource.example.com/.well-known/oauth-protected-resource/resource1"
        )
        #expect(
            try IETF.RFC.`9728`.Metadata.location(of: Self.uri("https://resource.example.com")).value
                == "https://resource.example.com/.well-known/oauth-protected-resource"
        )
        #expect(
            try IETF.RFC.`9728`.Metadata.location(of: Self.uri("https://resource.example.com/")).value
                == "https://resource.example.com/.well-known/oauth-protected-resource"
        )
    }

    @Test
    func `5.1 the challenge names the metadata before the Bearer parameters`() throws {
        let metadata = try Self.uri("https://resource.example.com/.well-known/oauth-protected-resource")
        #expect(
            IETF.RFC.`9728`.Challenge(metadata: metadata).header()
                == #"Bearer resource_metadata="https://resource.example.com/.well-known/oauth-protected-resource""#
        )
        let refused = IETF.RFC.`9728`.Challenge(metadata: metadata, bearer: .init(error: .invalidToken))
        #expect(
            refused.header()
                == #"Bearer resource_metadata="https://resource.example.com/.well-known/oauth-protected-resource", error="invalid_token""#
        )
        #expect(try IETF.RFC.`9728`.Challenge.parse(from: refused.header()) == refused)
    }

    @Test
    func `5.1 resource_metadata is read as a parameter, not inside another value`() throws {
        let header =
            #"Bearer error_description="see resource_metadata=\"x\"", resource_metadata="https://a.example/.well-known/oauth-protected-resource""#
        let challenge = try IETF.RFC.`9728`.Challenge.parse(from: header)
        #expect(challenge.metadata.value == "https://a.example/.well-known/oauth-protected-resource")
        #expect(challenge.bearer.errorDescription == #"see resource_metadata="x""#)
    }

    @Test
    func `3.2 metadata without optional members is written with its resource alone`() throws {
        let metadata = try IETF.RFC.`9728`.Metadata(resource: Self.uri("https://r.example"))
        #expect(Self.text(metadata.encoded()) == #"{"resource":"https://r.example"}"#)
    }

    @Test(
        arguments: [
            ("[]", .notAnObject),
            (#"{"resource":null}"#, .missingParameter("resource")),
            (#"{"resource":1}"#, .invalidParameter("resource", reason: "must be a JSON string")),
            (#"{"resource":"https://a b"}"#, .invalidParameter("resource", reason: "must be a URI")),
            (#"{"resource":"/tools"}"#, .invalidParameter("resource", reason: "must be an absolute https URI")),
            (#"{"resource":"https://r.example#a"}"#, .invalidParameter("resource", reason: "must not include a fragment")),
            (
                #"{"resource":"https://r.example","scopes_supported":"a"}"#,
                .invalidParameter("scopes_supported", reason: "must be a JSON array of strings")
            ),
            (
                #"{"resource":"https://r.example","scopes_supported":[1]}"#,
                .invalidParameter("scopes_supported", reason: "must be a JSON array of strings")
            ),
            (
                #"{"resource":"https://r.example","authorization_servers":["a b"]}"#,
                .invalidParameter("authorization_servers", reason: "must be a URI")
            ),
        ] as [(String, IETF.RFC.`9728`.Error)]
    )
    func `3.2 metadata that is not well formed names its fault`(text: String, error: IETF.RFC.`9728`.Error) {
        #expect(throws: error) { try IETF.RFC.`9728`.Metadata(decoding: Array(utf8: text)) }
    }

    @Test
    func `3.2 metadata that is no JSON is refused with the fault of RFC 8259`() {
        let error = #expect(throws: IETF.RFC.`9728`.Error.self) { try IETF.RFC.`9728`.Metadata(decoding: Array(utf8: "{")) }
        guard case .invalidJSON = error else {
            Issue.record("the fault is \(String(describing: error))")
            return
        }
    }

    @Test
    func `3.2 a null member is read as an absent one`() throws {
        let text = #"{"resource":"https://r.example","scopes_supported":null,"resource_name":null}"#
        #expect(
            try IETF.RFC.`9728`.Metadata(decoding: Array(utf8: text)) == IETF.RFC.`9728`.Metadata(resource: Self.uri("https://r.example"))
        )
    }

    @Test(
        arguments: [
            ("https://r.example?a=1", "https://r.example/.well-known/oauth-protected-resource?a=1"),
            ("https://r.example:8443/a?b=c://d/e", "https://r.example:8443/.well-known/oauth-protected-resource/a?b=c://d/e"),
            ("https://r.example#a/b", "https://r.example/.well-known/oauth-protected-resource#a/b"),
        ]
    )
    func `3.1 the well-known suffix follows the authority`(resource: String, location: String) throws {
        #expect(try IETF.RFC.`9728`.Metadata.location(of: Self.uri(resource)).value == location)
    }

    @Test(arguments: ["/tools", "//r.example/tools", "/a?b=https://c/d", "https:/a://b", "https:a", "https:", "urn:a://b"])
    func `3.1 a resource without a scheme and an authority has no location`(resource: String) {
        #expect(throws: IETF.RFC.`9728`.Error.invalidParameter("resource", reason: "must be an absolute https URI")) {
            try IETF.RFC.`9728`.Metadata.location(of: Self.uri(resource))
        }
    }

    @Test(
        arguments: [
            ("Basic realm=\"a\"", .invalidParameter("WWW-Authenticate", reason: "must be a Bearer challenge")),
            ("Bearer realm=\"a\"", .missingParameter("resource_metadata")),
            ("Bearer resource_metadata=\"a b\"", .invalidParameter("resource_metadata", reason: "must be a URI")),
        ] as [(String, IETF.RFC.`9728`.Error)]
    )
    func `5.1 a header without a readable metadata location names its fault`(header: String, error: IETF.RFC.`9728`.Error) {
        #expect(throws: error) { try IETF.RFC.`9728`.Challenge.parse(from: header) }
    }

    @Test
    func `5.1 every Bearer parameter is read back beside the metadata location`() throws {
        let challenge = IETF.RFC.`9728`.Challenge(
            metadata: try Self.uri("https://r.example/.well-known/oauth-protected-resource"),
            bearer: .init(realm: "a", scope: "b", error: .insufficientScope, errorDescription: "c", parameters: ["d": "e"])
        )
        #expect(try IETF.RFC.`9728`.Challenge.parse(from: challenge.header()) == challenge)
    }
}
