# ietf-rfc-9728

Use this package when a server guards a resource with OAuth 2.0 bearer tokens and tells clients where to sign in, or when a client reads that answer. Write the resource's metadata document with `IETF.RFC.`9728`.Metadata` and its `encoded()`, and serve it at `location`; read one back with `init(decoding:)`. Answer a request without a usable token with `IETF.RFC.`9728`.Challenge` and its `wwwAuthenticateHeaderValue()`; read a challenge with `parse(from:)`. Malformed input throws `IETF.RFC.`9728`.Error`. The package makes no HTTP requests. The bearer token itself and its error codes come from ietf-rfc-6750.

## Laws

- The metadata is a JSON object read and written with RFC 8259. Members are written in the RFC's order: `resource`, `authorization_servers`, `scopes_supported`, `bearer_methods_supported`, `resource_name`. An empty list or an absent name is not written. A member that is `null` counts as absent.
- `resource` is required, and must be an absolute `http` or `https` URI without a fragment.
- `bearer_methods_supported` holds only `header`, `body` and `query`; another value is refused.
- `location` puts `/.well-known/oauth-protected-resource` between the resource's authority and its path and query (section 3.1). A path of only `/` is dropped.
- A challenge writes `resource_metadata` first, then the parameters of the RFC 6750 challenge, separated by `, `.
- Writing a value and reading it back gives an equal value.
