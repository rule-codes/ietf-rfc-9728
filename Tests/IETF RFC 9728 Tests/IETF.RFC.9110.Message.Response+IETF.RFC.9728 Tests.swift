import Byte
import IETF_RFC_9110
import IETF_RFC_9728
import Testing

@Suite struct `IETF.RFC.9110.Message.Response+IETF.RFC.9728 Tests` {
    typealias Fixture = `IETF.RFC.9728 Tests`

    @Test
    func `5.1 a refusal carries its challenge with the status of its error`() throws {
        let metadata = try Fixture.uri("https://resource.example.com/.well-known/oauth-protected-resource")
        let cases: [(IETF.RFC.`6750`.Bearer.ErrorCode?, IETF.RFC.`9110`.Status)] = [
            (nil, .unauthorized), (.invalidToken, .unauthorized), (.invalidRequest, .badRequest), (.insufficientScope, .forbidden),
        ]
        for (error, status) in cases {
            let challenge = IETF.RFC.`9728`.Challenge(metadata: metadata, bearer: .init(error: error))
            let answer = IETF.RFC.`9110`.Message.Response<[Byte]>(challenge: challenge, content: [Byte](utf8: "no"))
            #expect(answer.status == status)
            #expect(answer.headers[.wwwAuthenticate].first?.text == challenge.header())
            #expect(answer.content == [Byte](utf8: "no"))
        }
    }

    @Test
    func `3.2 a resource's metadata is answered as JSON`() throws {
        let metadata = try IETF.RFC.`9728`.Metadata(resource: Fixture.uri("https://resource.example.com"))
        let answer = IETF.RFC.`9110`.Message.Response<[Byte]>(metadata: metadata)
        #expect(answer.status == .ok)
        #expect(answer.headers[.contentType].first?.text == "application/json")
        #expect(Fixture.text((answer.content ?? []).map(\.bitPattern)) == Fixture.text(metadata.encoded()))
    }
}
