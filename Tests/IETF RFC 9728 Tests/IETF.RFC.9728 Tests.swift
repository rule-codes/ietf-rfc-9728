import IETF_RFC_9728
import Testing

@Suite
struct `IETF.RFC.9728 Tests` {
    static func uri(_ string: String) throws(IETF.RFC.`3986`.Error) -> IETF.RFC.`3986`.URI {
        try IETF.RFC.`3986`.URI(string)
    }

    static func text(_ bytes: [UInt8]) -> String {
        String(decoding: bytes, as: UTF8.self)
    }
}

extension `IETF.RFC.9728 Tests` {
    @Test
    func `3.2 metadata is written in the RFC's member order`() throws {
        let metadata = try IETF.RFC.`9728`.Metadata(
            resource: Self.uri("https://resource.example.com/tools"),
            authorizationServers: [Self.uri("https://as1.example.com")],
            bearerMethods: [.header]
        )
        #expect(
            Self.text(metadata.encoded())
                == #"{"resource":"https://resource.example.com/tools","authorization_servers":["https://as1.example.com"],"bearer_methods_supported":["header"]}"#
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
            try IETF.RFC.`9728`.Metadata(decoding: Array(#"{"authorization_servers":[]}"#.utf8))
        }
    }

    @Test
    func `3.2 an unknown bearer method is refused`() {
        #expect(throws: IETF.RFC.`9728`.Error.self) {
            try IETF.RFC.`9728`.Metadata(decoding: Array(#"{"resource":"https://r.example","bearer_methods_supported":["cookie"]}"#.utf8))
        }
    }

    @Test
    func `1.2 an http resource is refused and an https one is read`() throws {
        #expect(throws: IETF.RFC.`9728`.Error.self) {
            try IETF.RFC.`9728`.Metadata(resource: Self.uri("http://resource.example.com"))
        }
        #expect(throws: IETF.RFC.`9728`.Error.self) {
            try IETF.RFC.`9728`.Metadata(decoding: Array(#"{"resource":"http://r.example"}"#.utf8))
        }
        let metadata = try IETF.RFC.`9728`.Metadata(decoding: Array(#"{"resource":"https://r.example"}"#.utf8))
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
}
