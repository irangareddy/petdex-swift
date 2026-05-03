import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import XCTest
@testable import Petdex

final class PetdexClientTests: XCTestCase {
    func testFetchManifestDecodesManifestPayload() async throws {
        let manifestJSON = """
        {
          "generatedAt": "2026-05-02T12:00:00Z",
          "total": 1,
          "featured": 1,
          "allPetsPackPath": "https://cdn.example.com/packs/petdex-approved.zip",
          "pets": [
            {
              "slug": "boba",
              "displayName": "Boba",
              "description": "A tiny otter with bubble tea.",
              "kind": "creature",
              "vibes": ["cozy", "playful"],
              "tags": ["otter", "tea"],
              "featured": true,
              "submittedBy": "Pet Builder",
              "installCommand": "curl -sSf https://petdex.example.com/install/boba | sh",
              "pageUrl": "https://petdex.example.com/pets/boba",
              "spritesheetUrl": "https://cdn.example.com/boba/spritesheet.webp",
              "petJsonUrl": "https://cdn.example.com/boba/pet.json",
              "zipUrl": "https://cdn.example.com/boba.zip"
            }
          ]
        }
        """

        let client = makeClient { request in
            XCTAssertEqual(request.httpMethod, "GET")
            XCTAssertEqual(request.url?.path, "/api/manifest")
            return try Self.response(
                url: request.url!,
                body: Data(manifestJSON.utf8)
            )
        }

        let manifest = try await client.fetchManifest()

        XCTAssertEqual(manifest.total, 1)
        XCTAssertEqual(manifest.featured, 1)
        XCTAssertEqual(manifest.pets.first?.slug, "boba")
        XCTAssertEqual(manifest.pets.first?.kind, .creature)
        XCTAssertEqual(manifest.pets.first?.vibes, [.cozy, .playful])
    }

    func testSearchPetsBuildsExpectedQueryAndDecodesResponse() async throws {
        let searchJSON = """
        {
          "pets": [
            {
              "id": "pet_123",
              "slug": "boba",
              "displayName": "Boba",
              "description": "A tiny otter with bubble tea.",
              "spritesheetPath": "https://cdn.example.com/boba/spritesheet.webp",
              "petJsonPath": "https://cdn.example.com/boba/pet.json",
              "zipUrl": "https://cdn.example.com/boba.zip",
              "approvalState": "approved",
              "featured": true,
              "kind": "creature",
              "vibes": ["cozy", "playful"],
              "tags": ["otter", "tea"],
              "submittedBy": {
                "name": "Pet Builder",
                "url": "https://example.com",
                "imageUrl": "https://example.com/avatar.png"
              },
              "importedAt": "2026-05-02T12:00:00Z",
              "qa": {
                "contactSheetPath": "https://cdn.example.com/boba/contact-sheet.webp"
              },
              "metrics": {
                "installCount": 12,
                "zipDownloadCount": 8,
                "likeCount": 5
              }
            }
          ],
          "total": 1,
          "nextCursor": 12,
          "facets": {
            "kinds": {
              "creature": 1,
              "object": 0,
              "character": 0
            },
            "vibes": {
              "cozy": 1,
              "playful": 1
            }
          }
        }
        """

        let client = makeClient { request in
            XCTAssertEqual(request.httpMethod, "GET")

            let components = try XCTUnwrap(
                URLComponents(url: try XCTUnwrap(request.url), resolvingAgainstBaseURL: false)
            )
            XCTAssertEqual(components.path, "/api/pets/search")

            let items = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value) })
            XCTAssertEqual(items["q"], "otter")
            XCTAssertEqual(items["kinds"], "creature")
            XCTAssertEqual(items["vibes"], "cozy,playful")
            XCTAssertEqual(items["sort"], "popular")
            XCTAssertEqual(items["cursor"], "24")
            XCTAssertEqual(items["limit"], "12")

            return try Self.response(
                url: request.url!,
                body: Data(searchJSON.utf8)
            )
        }

        let response = try await client.searchPets(
            query: "otter",
            kinds: [.creature],
            vibes: [.cozy, .playful],
            sort: .popular,
            cursor: 24,
            limit: 12
        )

        XCTAssertEqual(response.total, 1)
        XCTAssertEqual(response.nextCursor, 12)
        XCTAssertEqual(response.pets.first?.metrics.installCount, 12)
        XCTAssertEqual(response.pets.first?.submittedBy?.name, "Pet Builder")
    }

    func testTrackZipDownloadUsesPost() async throws {
        let client = makeClient { request in
            XCTAssertEqual(request.httpMethod, "POST")
            XCTAssertEqual(request.url?.path, "/api/pets/boba/track-zip")
            return try Self.response(
                url: request.url!,
                body: Data(#"{"ok":true}"#.utf8)
            )
        }

        try await client.trackZipDownload(for: "boba")
    }

    private func makeClient(
        handler: @escaping @Sendable (URLRequest) throws -> (HTTPURLResponse, Data)
    ) -> PetdexClient {
        MockURLProtocol.handler = handler

        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]

        return PetdexClient(
            baseURL: URL(string: "https://petdex.example.com")!,
            session: URLSession(configuration: configuration)
        )
    }

    private static func response(url: URL, body: Data) throws -> (HTTPURLResponse, Data) {
        let response = try XCTUnwrap(
            HTTPURLResponse(
                url: url,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )
        )
        return (response, body)
    }
}

private final class MockURLProtocol: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var handler: (@Sendable (URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let handler = Self.handler else {
            XCTFail("Missing request handler")
            return
        }

        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
