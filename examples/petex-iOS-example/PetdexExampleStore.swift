//
//  PetdexExampleStore.swift
//  petex-iOS-example
//
//  Created by Codex on 5/2/26.
//

import Foundation
import Observation
import Petdex

@MainActor
@Observable
final class PetdexExampleStore {
    var isLoading = false
    var isLoadingMore = false
    var errorMessage: String?
    var totalPets = 0
    var allPets: [PetSummary] = []
    var query = ""
    var selectedKind: PetdexPetKind?
    var selectedVibe: PetdexPetVibe?

    var loadedPetsCount: Int {
        allPets.count
    }

    var canLoadMore: Bool {
        nextCursor != nil
    }

    private let client: PetdexClient
    private let pageSize = 24
    private var nextCursor: Int?
    private var currentRequest = PetdexSearchRequest(sort: .curated, limit: 24)
    private var hasLoaded = false

    init(client: PetdexClient = PetdexClient()) {
        self.client = client
    }

    func loadIfNeeded() async {
        guard hasLoaded == false else { return }

        if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" {
            totalPets = 42
            allPets = [
                PetSummary(
                    id: "preview-boba",
                    name: "Boba",
                    subtitle: "A tiny otter companion with a cup of tea.",
                    tags: "cozy • playful",
                    accent: "Creature"
                ),
                PetSummary(
                    id: "preview-nova",
                    name: "Nova",
                    subtitle: "A soft little guide for your coding sessions.",
                    tags: "focused • wholesome",
                    accent: "Character"
                )
            ]
            nextCursor = nil
            currentRequest = makeRequest()
            hasLoaded = true
            return
        }

        await load()
    }

    func load() async {
        guard isLoading == false else { return }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            currentRequest = makeRequest()
            let response = try await client.searchPets(currentRequest)

            totalPets = response.total
            allPets = response.pets.map(PetSummary.init(pet:))
            nextCursor = response.nextCursor
            hasLoaded = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func updateFilters(
        query: String,
        selectedKind: PetdexPetKind?,
        selectedVibe: PetdexPetVibe?
    ) async {
        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtersChanged = normalizedQuery != self.query
            || selectedKind != self.selectedKind
            || selectedVibe != self.selectedVibe

        self.query = normalizedQuery
        self.selectedKind = selectedKind
        self.selectedVibe = selectedVibe

        guard filtersChanged || hasLoaded == false else { return }
        await load()
    }

    func loadMoreIfNeeded(currentPetID: PetSummary.ID) async {
        guard canLoadMore, isLoading == false, isLoadingMore == false else { return }
        guard let currentIndex = allPets.firstIndex(where: { $0.id == currentPetID }) else { return }

        let thresholdIndex = max(allPets.count - 6, 0)
        guard currentIndex >= thresholdIndex else { return }

        await loadMore()
    }

    private func loadMore() async {
        guard let nextCursor, isLoadingMore == false else { return }

        isLoadingMore = true
        defer { isLoadingMore = false }

        do {
            var nextRequest = currentRequest
            nextRequest = PetdexSearchRequest(
                query: nextRequest.query,
                kinds: nextRequest.kinds,
                vibes: nextRequest.vibes,
                sort: nextRequest.sort,
                cursor: nextCursor,
                limit: pageSize
            )
            let response = try await client.searchPets(nextRequest)

            let existingIDs = Set(allPets.map(\.id))
            let newPets = response.pets
                .map(PetSummary.init(pet:))
                .filter { existingIDs.contains($0.id) == false }

            allPets.append(contentsOf: newPets)
            totalPets = response.total
            self.nextCursor = response.nextCursor
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func makeRequest() -> PetdexSearchRequest {
        PetdexSearchRequest(
            query: query.isEmpty ? nil : query,
            kinds: selectedKind.map { [$0] } ?? [],
            vibes: selectedVibe.map { [$0] } ?? [],
            sort: .curated,
            cursor: nil,
            limit: pageSize
        )
    }
}

struct PetSummary: Identifiable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    let tags: String
    let accent: String
    let spritesheetURL: URL?

    init(id: String, name: String, subtitle: String, tags: String, accent: String, spritesheetURL: URL? = nil) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.tags = tags
        self.accent = accent
        self.spritesheetURL = spritesheetURL
    }
    init(pet: PetdexPet) {
        id = pet.slug
        name = pet.displayName
        subtitle = pet.description
        let visibleTags = pet.vibes.map(\.rawValue)
        tags = visibleTags.isEmpty ? pet.tags.prefix(3).joined(separator: " • ") : visibleTags.joined(separator: " • ")
        accent = pet.kind.rawValue.capitalized
        spritesheetURL = URL(string: pet.spritesheetPath)
    }
}
