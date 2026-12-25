#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import IETF_RFC_9110
    import IETF_RFC_9728
    import Testing

    extension Allocations {
        static let resource: IETF.RFC.`3986`.URI = {
            do throws(IETF.RFC.`3986`.Error) { return try .init("https://resource.example.com/tools") } catch { fatalError("a literal is valid") }
        }()

        static let metadata: IETF.RFC.`9728`.Metadata = {
            do throws(IETF.RFC.`9728`.Error) { return try .init(resource: resource) } catch { fatalError("a literal is valid") }
        }()

        @Test
        func `Metadata built from a resource`() {
            Self.record("IETF.RFC.`9728`.Metadata.init(resource:authorizationServers:scopes:bearerMethods:name:)", expected: 0) {
                do throws(IETF.RFC.`9728`.Error) { Benchmark.consume(try IETF.RFC.`9728`.Metadata(resource: Self.resource)) } catch {}
            }
        }

        @Test
        func `Metadata json`() {
            Self.record("IETF.RFC.`9728`.Metadata.json", expected: 1) {
                // CEILING: the object is a new dictionary of the members
                Benchmark.consume(Self.metadata.json)
            }
        }

        @Test
        func `Metadata encoded`() {
            Self.record("IETF.RFC.`9728`.Metadata.encoded()", expected: 4) {
                // CEILING: the bytes are a new array written from the JSON object
                Benchmark.consume(Self.metadata.encoded())
            }
        }

        @Test
        func `Metadata read from json`() {
            let object = Self.metadata.json
            Self.record("IETF.RFC.`9728`.Metadata.init(json:)", expected: 20) {
                // CEILING: each member is read into a URI, a string or an array held on the heap
                do throws(IETF.RFC.`9728`.Error) { Benchmark.consume(try IETF.RFC.`9728`.Metadata(json: object)) } catch {}
            }
        }

        @Test
        func `Metadata read from bytes`() {
            let bytes = Self.metadata.encoded()
            Self.record("IETF.RFC.`9728`.Metadata.init(decoding:)", expected: 73) {
                // CEILING: the bytes are parsed into a JSON object, whose members and strings are heap values
                do throws(IETF.RFC.`9728`.Error) { Benchmark.consume(try IETF.RFC.`9728`.Metadata(decoding: bytes)) } catch {}
            }
        }

        @Test
        func `Metadata location`() {
            Self.record("IETF.RFC.`9728`.Metadata.location", expected: 33) {
                // CEILING: the location is a new URI built from strings and parsed again
                do throws(IETF.RFC.`9728`.Error) { Benchmark.consume(try Self.metadata.location) } catch {}
            }
        }

        @Test
        func `Metadata location of a resource`() {
            Self.record("IETF.RFC.`9728`.Metadata.location(of:)", expected: 33) {
                // CEILING: the location is a new URI built from strings and parsed again
                do throws(IETF.RFC.`9728`.Error) { Benchmark.consume(try IETF.RFC.`9728`.Metadata.location(of: Self.resource)) } catch {}
            }
        }

        @Test
        func `Challenge built from a location`() {
            Self.record("IETF.RFC.`9728`.Challenge.init(metadata:bearer:)", expected: 0) {
                Benchmark.consume(IETF.RFC.`9728`.Challenge(metadata: Self.resource))
            }
        }

        @Test
        func `Challenge header`() {
            let challenge = IETF.RFC.`9728`.Challenge(metadata: Self.resource)
            Self.record("IETF.RFC.`9728`.Challenge.header()", expected: 2) {
                // CEILING: the header is a new string joined from the metadata location and the bearer parameters
                Benchmark.consume(challenge.header())
            }
        }

        @Test
        func `Response refusing with a challenge`() {
            let challenge = IETF.RFC.`9728`.Challenge(metadata: Self.resource)
            Self.record("IETF.RFC.`9110`.Message.Response.init(challenge:content:)", expected: 3) {
                // CEILING: the response holds a new array of header fields and the new string of the challenge header
                Benchmark.consume(IETF.RFC.`9110`.Message.Response<[Byte]>(challenge: challenge))
            }
        }

        @Test
        func `Response answering with metadata`() {
            let metadata = Self.metadata
            Self.record("IETF.RFC.`9110`.Message.Response.init(metadata:)", expected: 3) {
                // CEILING: the response holds new header fields, and as its content a new array of the bytes encoded from the metadata
                Benchmark.consume(IETF.RFC.`9110`.Message.Response<[Byte]>(metadata: metadata))
            }
        }
    }
#endif
