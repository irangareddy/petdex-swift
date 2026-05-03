//
//  ContentView.swift
//  petex-iOS-example
//
//  Created by Ranga Reddy Nukala on 5/2/26.
//

import SwiftUI
import Petdex

struct ContentView: View {
    @State private var store = PetdexExampleStore()
    @State private var searchText = ""
    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
    ]

    var body: some View {
        NavigationStack {
            Group {
                if store.isLoading && store.allPets.isEmpty {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 18) {
                            hero
                            skeletonStatRow
                            skeletonControls
                            skeletonGallerySection
                        }
                        .padding(16)
                    }
                    .background(AppTheme.pageBackground)
                } else if let errorMessage = store.errorMessage,
                          store.allPets.isEmpty {
                    ContentUnavailableView(
                        "Couldn't Load Petdex",
                        systemImage: "wifi.exclamationmark",
                        description: Text(errorMessage)
                    )
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 18) {
                            hero
                            statRow
                            controls
                            gallerySection
                            creditsSection

                            if let errorMessage = store.errorMessage {
                                Text(errorMessage)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(16)
                    }
                    .background(AppTheme.pageBackground)
                    .refreshable {
                        await store.load()
                    }
                }
            }
            .navigationTitle("Petdex Gallery")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                await store.loadIfNeeded()
                searchText = store.query
            }
            .task(id: searchText) {
                do {
                    try await Task.sleep(for: .milliseconds(300))
                } catch {
                    return
                }

                await store.updateFilters(
                    query: searchText,
                    selectedKind: store.selectedKind,
                    selectedVibe: store.selectedVibe
                )
            }
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Public pets from the original Petdex project, with a Swift package and iOS gallery implementation.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text("Original creator: Railly Hugo. Swift package + iOS example: Ranga Reddy.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var statRow: some View {
        HStack(spacing: 10) {
            StatCard(title: "Loaded", value: "\(store.loadedPetsCount)", tint: .blue)
            StatCard(title: "Total", value: "\(store.totalPets)", tint: .orange)
        }
    }

    private var skeletonStatRow: some View {
        HStack(spacing: 10) {
            SkeletonStatCard()
            SkeletonStatCard()
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Search pets, vibes, tags", text: $searchText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(AppTheme.cardBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(AppTheme.cardStroke, lineWidth: 1)
                )

            FilterScrollRow(
                title: "Kind",
                items: PetdexPetKind.allCases,
                selected: store.selectedKind,
                label: { $0.rawValue.capitalized }
            ) { kind in
                Task {
                    await store.updateFilters(
                        query: searchText,
                        selectedKind: store.selectedKind == kind ? nil : kind,
                        selectedVibe: store.selectedVibe
                    )
                }
            }

            FilterScrollRow(
                title: "Vibe",
                items: PetdexPetVibe.allCases,
                selected: store.selectedVibe,
                label: { $0.rawValue.capitalized }
            ) { vibe in
                Task {
                    await store.updateFilters(
                        query: searchText,
                        selectedKind: store.selectedKind,
                        selectedVibe: store.selectedVibe == vibe ? nil : vibe
                    )
                }
            }
        }
    }

    private var skeletonControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(AppTheme.cardBackground)
                .frame(height: 46)
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AppTheme.cardBackground)
                .frame(height: 34)
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AppTheme.cardBackground)
                .frame(height: 34)
        }
        .redacted(reason: .placeholder)
    }

    private var gallerySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("All Pets")
                .font(.title3.bold())
            Text("Cursor-paginated gallery with lazy loading and cached sprite sheets.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(store.allPets) { pet in
                    PetCard(pet: pet)
                        .task {
                            await store.loadMoreIfNeeded(currentPetID: pet.id)
                        }
                }
            }

            if store.isLoadingMore {
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(0..<2, id: \.self) { _ in
                        SkeletonPetCard()
                    }
                }
            }
        }
    }

    private var creditsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Credits")
                .font(.headline)

            Text("Original creator of Petdex, npm package, and ecosystem: Railly Hugo ~ Hunter.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                Link("GitHub Sponsor", destination: URL(string: "https://github.com/sponsors/Railly")!)
                Link("X / @RaillyHugo", destination: URL(string: "https://x.com/RaillyHugo")!)
            }
            .font(.footnote.weight(.medium))

            Text("Swift package and iOS example implementation by Ranga Reddy.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(AppTheme.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(AppTheme.cardStroke, lineWidth: 1)
        )
    }

    private var skeletonGallerySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("All Pets")
                .font(.title3.bold())
            Text("Cursor-paginated gallery with lazy loading and cached sprite sheets.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(0..<6, id: \.self) { _ in
                    SkeletonPetCard()
                }
            }
        }
        .redacted(reason: .placeholder)
    }
}

#Preview {
    ContentView()
}

private struct StatCard: View {
    @Environment(\.colorScheme) private var colorScheme

    let title: String
    let value: String
    let tint: Color

    var body: some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            Spacer(minLength: 8)

            Text(value)
                .font(.headline.bold())
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(AppTheme.cardBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(tint.opacity(0.2), lineWidth: 1)
        )
        .shadow(
            color: colorScheme == .dark ? Color.black.opacity(0.22) : Color.black.opacity(0.03),
            radius: colorScheme == .dark ? 6 : 8,
            y: 4
        )
    }
}

private struct SkeletonStatCard: View {
    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Color.secondary.opacity(0.18))
                .frame(width: 54, height: 10)
            Spacer(minLength: 8)
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Color.secondary.opacity(0.18))
                .frame(width: 28, height: 16)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(AppTheme.cardBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(AppTheme.cardStroke, lineWidth: 1)
        )
        .redacted(reason: .placeholder)
    }
}

private struct FilterScrollRow<Item: Hashable>: View {
    let title: String
    let items: [Item]
    let selected: Item?
    let label: (Item) -> String
    let action: (Item) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(items, id: \.self) { item in
                        let isSelected = selected == item

                        Button(label(item)) {
                            action(item)
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(
                            isSelected
                                ? AppTheme.accent
                                : AppTheme.cardBackground,
                            in: Capsule()
                        )
                        .foregroundStyle(isSelected ? Color.white : Color.primary)
                        .overlay(
                            Capsule()
                                .strokeBorder(
                                    isSelected
                                        ? AppTheme.accent
                                        : AppTheme.cardStroke,
                                    lineWidth: 1
                                )
                        )
                    }
                }
                .padding(.vertical, 1)
            }
        }
    }
}

private struct PetCard: View {
    @Environment(\.colorScheme) private var colorScheme

    let pet: PetSummary

    private let titleHeight: CGFloat = 24
    private let subtitleHeight: CGFloat = 54
    private let tagsHeight: CGFloat = 22

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: 0) {
                HStack {
                    Text(pet.name)
                        .font(.caption2.monospaced())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer()
                    Text(pet.accent.uppercased())
                        .font(.caption2.monospaced())
                        .foregroundStyle(AppTheme.accent)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .padding(.top, 10)

                Spacer(minLength: 6)

                AnimatedPetSprite(imageURL: pet.spritesheetURL)

                Spacer(minLength: 6)
            }
            .frame(height: 184)
            .frame(maxWidth: .infinity)
            .background(
                LinearGradient(
                    colors: [
                        AppTheme.headerTop,
                        AppTheme.headerBottom,
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(AppTheme.divider)
                    .frame(height: 1)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(pet.name)
                    .font(.headline.weight(.semibold))
                    .lineLimit(1)
                    .frame(height: titleHeight, alignment: .topLeading)

                Text(pet.subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .frame(height: subtitleHeight, alignment: .topLeading)

                if pet.tags.isEmpty == false {
                    Text(pet.tags)
                        .font(.caption2.monospaced())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .frame(height: tagsHeight, alignment: .topLeading)
                } else {
                    Color.clear
                        .frame(height: tagsHeight)
                }
            }
            .padding(12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(AppTheme.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(AppTheme.cardStrokeStrong, lineWidth: 1)
        )
        .shadow(
            color: colorScheme == .dark ? Color.black.opacity(0.24) : Color.black.opacity(0.06),
            radius: colorScheme == .dark ? 8 : 10,
            y: 6
        )
    }
}

private struct SkeletonPetCard: View {
    @Environment(\.colorScheme) private var colorScheme

    private let titleHeight: CGFloat = 24
    private let subtitleHeight: CGFloat = 54
    private let tagsHeight: CGFloat = 22

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            RoundedRectangle(cornerRadius: 0, style: .continuous)
                .fill(AppTheme.headerBottom)
                .frame(height: 184)
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(AppTheme.skeletonBlock)
                        .frame(width: 136, height: 144)
                }

            VStack(alignment: .leading, spacing: 6) {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.secondary.opacity(0.18))
                    .frame(width: 88, height: titleHeight)

                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.secondary.opacity(0.18))
                    .frame(maxWidth: .infinity)
                    .frame(height: subtitleHeight)

                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.secondary.opacity(0.14))
                    .frame(width: 96, height: tagsHeight)
            }
            .padding(12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(AppTheme.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(AppTheme.cardStrokeStrong, lineWidth: 1)
        )
        .shadow(
            color: colorScheme == .dark ? Color.black.opacity(0.22) : Color.black.opacity(0.05),
            radius: colorScheme == .dark ? 8 : 10,
            y: 6
        )
        .redacted(reason: .placeholder)
    }
}

private enum AppTheme {
    static let pageBackground = Color(uiColor: .systemGroupedBackground)
    static let cardBackground = Color(uiColor: .secondarySystemGroupedBackground)
    static let headerTop = Color(uiColor: .tertiarySystemGroupedBackground)
    static let headerBottom = Color(uiColor: .secondarySystemGroupedBackground)
    static let divider = Color(uiColor: .separator)
    static let cardStroke = Color(uiColor: .separator).opacity(0.28)
    static let cardStrokeStrong = Color(red: 0.78, green: 0.81, blue: 0.98).opacity(0.7)
    static let skeletonBlock = Color(uiColor: .tertiarySystemFill)
    static let accent = Color(red: 0.39, green: 0.47, blue: 0.96)
}
