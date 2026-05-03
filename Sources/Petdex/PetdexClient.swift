import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct PetdexClient {
    public static let productionBaseURL = URL(string: "https://petdex.crafter.run")!

    public let baseURL: URL

    private let session: URLSession

    public init(
        baseURL: URL = PetdexClient.productionBaseURL,
        session: URLSession = .shared
    ) {
        self.baseURL = baseURL
        self.session = session
    }

    public func fetchManifest() async throws -> PetdexManifest {
        let data = try await send(
            method: "GET",
            pathComponents: ["api", "manifest"]
        )
        return try decode(PetdexManifest.self, from: data)
    }

    public func searchPets(
        _ request: PetdexSearchRequest = .init()
    ) async throws -> PetdexSearchResponse {
        var queryItems: [URLQueryItem] = []

        if let query = request.query, query.isEmpty == false {
            queryItems.append(URLQueryItem(name: "q", value: query))
        }
        if request.kinds.isEmpty == false {
            queryItems.append(
                URLQueryItem(
                    name: "kinds",
                    value: request.kinds.map(\.rawValue).joined(separator: ",")
                )
            )
        }
        if request.vibes.isEmpty == false {
            queryItems.append(
                URLQueryItem(
                    name: "vibes",
                    value: request.vibes.map(\.rawValue).joined(separator: ",")
                )
            )
        }

        queryItems.append(URLQueryItem(name: "sort", value: request.sort.rawValue))

        if let cursor = request.cursor {
            queryItems.append(URLQueryItem(name: "cursor", value: String(cursor)))
        }
        if let limit = request.limit {
            queryItems.append(URLQueryItem(name: "limit", value: String(limit)))
        }

        let data = try await send(
            method: "GET",
            pathComponents: ["api", "pets", "search"],
            queryItems: queryItems
        )
        return try decode(PetdexSearchResponse.self, from: data)
    }

    public func searchPets(
        query: String? = nil,
        kinds: [PetdexPetKind] = [],
        vibes: [PetdexPetVibe] = [],
        sort: PetdexSortKey = .curated,
        cursor: Int? = nil,
        limit: Int? = nil
    ) async throws -> PetdexSearchResponse {
        try await searchPets(
            PetdexSearchRequest(
                query: query,
                kinds: kinds,
                vibes: vibes,
                sort: sort,
                cursor: cursor,
                limit: limit
            )
        )
    }

    public func fetchLikeStatus(for slug: String) async throws -> PetdexLikeStatus {
        let data = try await send(
            method: "GET",
            pathComponents: ["api", "pets", slug, "like"]
        )
        return try decode(PetdexLikeStatus.self, from: data)
    }

    public func trackZipDownload(for slug: String) async throws {
        _ = try await send(
            method: "POST",
            pathComponents: ["api", "pets", slug, "track-zip"]
        )
    }

    private func send(
        method: String,
        pathComponents: [String],
        queryItems: [URLQueryItem] = []
    ) async throws -> Data {
        let url = try makeURL(pathComponents: pathComponents, queryItems: queryItems)
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await session.data(for: request)
        guard let response = response as? HTTPURLResponse else {
            throw PetdexError.invalidResponse
        }

        guard (200 ..< 300).contains(response.statusCode) else {
            let body = data.isEmpty ? nil : String(data: data, encoding: .utf8)
            throw PetdexError.requestFailed(statusCode: response.statusCode, body: body)
        }

        return data
    }

    private func makeURL(
        pathComponents: [String],
        queryItems: [URLQueryItem]
    ) throws -> URL {
        let url = pathComponents.reduce(baseURL) { partialURL, component in
            partialURL.appendingPathComponent(component)
        }

        guard queryItems.isEmpty == false else {
            return url
        }

        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            throw PetdexError.invalidResponse
        }
        components.queryItems = queryItems

        guard let resolvedURL = components.url else {
            throw PetdexError.invalidResponse
        }
        return resolvedURL
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(T.self, from: data)
    }
}
