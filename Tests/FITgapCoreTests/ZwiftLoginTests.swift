import Foundation
import Testing
@testable import FITgapCore

/// Answers every token request as Keycloak does for refused credentials or an invalid refresh token.
private final class RefusingTokens: URLProtocol, @unchecked Sendable {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        let body = #"{"error":"invalid_grant","error_description":"Invalid user credentials","session":"secret"}"#
        client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: 401,
                                                            httpVersion: nil, headerFields: nil)!, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

@Test func zwiftRefusedSignInNamesTheReasonButRefreshStillMeansExpired() async throws {
    let config = URLSessionConfiguration.ephemeral
    config.protocolClasses = [RefusingTokens.self]
    let client = ZwiftProbe(session: URLSession(configuration: config))
    defer { client.close() }
    do {
        _ = try await client.connect(username: "rider@example.com", password: "wrong")
        Issue.record("Refused sign-in succeeded")
    } catch let error as LoginRejected {
        #expect(error.source == .zwift)
        #expect(error.reason == "invalid_grant: Invalid user credentials")
        #expect(error.diagnostic.contains("HTTP 401 {error, error_description, session}"))
        #expect(!error.diagnostic.contains("secret"))
    }
    do {
        _ = try await client.refresh(Credentials(accessToken: "a", refreshToken: "r", expiresAt: nil))
        Issue.record("Refused refresh succeeded")
    } catch let error as ProbeError {
        guard case .http(401) = error else { Issue.record("Unexpected \(error)"); return }
    }
}

@Test func zwiftRejectionIgnoresUnexpectedErrorCodes() {
    let error = ZwiftProbe.rejected(Data(#"{"error":"Bad <b>code</b>"}"#.utf8), status: 400)
    #expect(error.reason == nil)
    #expect(ZwiftProbe.rejected(Data("not json".utf8), status: 401).detail == "HTTP 401 {}")
}
