#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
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
            Self.record("IETF.RFC.`9728`.Challenge.header()", expected: 4) {
                // CEILING: the header is a new string joined from the metadata location and the bearer parameters
                Benchmark.consume(challenge.header())
            }
        }
    }
#endif
