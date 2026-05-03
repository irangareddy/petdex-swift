import Foundation

public enum PetdexApprovalState: String, Codable, CaseIterable, Sendable {
    case approved
    case needsReview = "needs-review"
    case needsRepair = "needs-repair"
}

public enum PetdexPetKind: String, Codable, CaseIterable, Sendable {
    case creature
    case object
    case character
}

public enum PetdexPetVibe: String, Codable, CaseIterable, Sendable {
    case cozy
    case calm
    case playful
    case cheerful
    case focused
    case mischievous
    case heroic
    case edgy
    case mystical
    case wholesome
    case chaotic
    case melancholic
}

public enum PetdexSortKey: String, Codable, CaseIterable, Sendable {
    case curated
    case popular
    case installed
    case alpha
}

public struct PetdexCredit: Codable, Hashable, Sendable {
    public let name: String
    public let url: String?
    public let imageUrl: String?
}

public struct PetdexQualityAssurance: Codable, Hashable, Sendable {
    public let contactSheetPath: String?
}

public struct PetdexMetrics: Codable, Hashable, Sendable {
    public let installCount: Int
    public let zipDownloadCount: Int
    public let likeCount: Int
}

public struct PetdexPet: Codable, Hashable, Sendable {
    public let id: String
    public let slug: String
    public let displayName: String
    public let description: String
    public let spritesheetPath: String
    public let petJsonPath: String
    public let zipUrl: String?
    public let approvalState: PetdexApprovalState
    public let featured: Bool?
    public let kind: PetdexPetKind
    public let vibes: [PetdexPetVibe]
    public let tags: [String]
    public let submittedBy: PetdexCredit?
    public let importedAt: Date
    public let qa: PetdexQualityAssurance
    public let metrics: PetdexMetrics
}

public struct PetdexManifestPet: Codable, Hashable, Sendable {
    public let slug: String
    public let displayName: String
    public let description: String
    public let kind: PetdexPetKind
    public let vibes: [PetdexPetVibe]
    public let tags: [String]
    public let featured: Bool
    public let submittedBy: String?
    public let installCommand: String
    public let pageUrl: String
    public let spritesheetUrl: String
    public let petJsonUrl: String
    public let zipUrl: String?
}

public struct PetdexManifest: Codable, Hashable, Sendable {
    public let generatedAt: Date
    public let total: Int
    public let featured: Int
    public let allPetsPackPath: String
    public let pets: [PetdexManifestPet]
}

public struct PetdexSearchFacets: Codable, Hashable, Sendable {
    public let kinds: [String: Int]
    public let vibes: [String: Int]
}

public struct PetdexSearchResponse: Codable, Hashable, Sendable {
    public let pets: [PetdexPet]
    public let total: Int
    public let nextCursor: Int?
    public let facets: PetdexSearchFacets
}

public struct PetdexLikeStatus: Codable, Hashable, Sendable {
    public let count: Int
    public let liked: Bool
}

public struct PetdexSearchRequest: Hashable, Sendable {
    public let query: String?
    public let kinds: [PetdexPetKind]
    public let vibes: [PetdexPetVibe]
    public let sort: PetdexSortKey
    public let cursor: Int?
    public let limit: Int?

    public init(
        query: String? = nil,
        kinds: [PetdexPetKind] = [],
        vibes: [PetdexPetVibe] = [],
        sort: PetdexSortKey = .curated,
        cursor: Int? = nil,
        limit: Int? = nil
    ) {
        self.query = query
        self.kinds = kinds
        self.vibes = vibes
        self.sort = sort
        self.cursor = cursor
        self.limit = limit
    }
}
