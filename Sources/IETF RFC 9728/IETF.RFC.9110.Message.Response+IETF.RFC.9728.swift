public import Byte
public import IETF_RFC_9110

extension IETF.RFC.`9110`.Message.Response where Content == [Byte] {
    public init(challenge: IETF.RFC.`9728`.Challenge, content: [Byte] = []) {
        let status: IETF.RFC.`9110`.Status =
            switch challenge.bearer.error {
            case .invalidRequest: .badRequest
            case .insufficientScope: .forbidden
            case .invalidToken, nil: .unauthorized
            }
        self.init(
            status: status,
            headers: [IETF.RFC.`9110`.Field(name: .wwwAuthenticate, value: IETF.RFC.`9110`.Field.Value(unchecked: challenge.header()))],
            content: content
        )
    }

    public init(metadata: IETF.RFC.`9728`.Metadata) {
        self.init(
            status: .ok,
            headers: [IETF.RFC.`9110`.Field(name: .contentType, value: IETF.RFC.`9110`.Field.Value(unchecked: "application/json"))],
            content: metadata.encoded().map(Byte.init(bitPattern:))
        )
    }
}
