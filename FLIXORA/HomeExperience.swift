import SwiftUI

private enum HomeCategory: String, CaseIterable, Identifiable {
    case all = "For You"
    case movies = "Movies"
    case anime = "Anime"
    case series = "Web Series"
    case drama = "Drama"
    case tv = "TV Shows"
    var id: String { rawValue }

    func matches(_ media: FlixoraHomeMedia, sectionTitle: String) -> Bool {
        guard self != .all else { return true }
        let genre = media.genre.lowercased()
        let section = sectionTitle.lowercased()

        // Prefer the provider's explicit subject type. Use genre/section hints only
        // when the provider has not supplied a recognized type.
        switch media.subjectType {
        case 1: return self == .movies
        case 2: return self == .series
        case 3: return self == .drama
        case 4: return self == .anime
        case 6: return self == .tv
        default:
            switch self {
            case .all: return true
            case .movies:
                return !media.isSeries && !genre.contains("anime") && !genre.contains("drama") && !genre.contains("tv")
            case .anime:
                return genre.contains("anime") || section.contains("anime")
            case .series:
                return media.isSeries && !genre.contains("anime") && !genre.contains("drama") && !section.contains("anime") && !section.contains("drama")
            case .drama:
                return genre.contains("drama") || section.contains("drama")
            case .tv:
                return section.contains("tv") || section.contains("show")
            }
        }
    }
}

struct FlixoraHomeMedia: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let isSeries: Bool
    let detailPath: String
    let cover: String
    let backdrop: String
    let rating: String
    let year: String
    let genre: String
    let country: String
    let description: String
    let durationMin: Int
    let subjectType: Int

    var typeLabel: String {
        switch subjectType {
        case 1: return "Movie"
        case 2: return "Series"
        case 3: return "Drama"
        case 4: return "Anime"
        case 6: return "TV Show"
        default: return isSeries ? "Series" : "Movie"
        }
    }
}

struct FlixoraHomeSection: Codable, Identifiable {
    let title: String
    let items: [FlixoraHomeMedia]
    let ranked: Bool
    let isBanner: Bool
    var id: String { title }
}

@MainActor
final class FlixoraHomeStore: ObservableObject {
    @Published private(set) var sections: [FlixoraHomeSection] = []
    @Published private(set) var suggestions: [String] = []
    @Published private(set) var searchResults: [FlixoraHomeMedia] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isSearching = false
    @Published private(set) var message: String?

    private let cacheKey = "flixora.ios.home.sections.v1"

    func load() async {
        if sections.isEmpty, let cached = UserDefaults.standard.data(forKey: cacheKey),
           let decoded = try? JSONDecoder().decode([FlixoraHomeSection].self, from: cached) {
            sections = decoded
        }
        guard sections.isEmpty || message != nil else {
            // Still refresh once on each screen appearance to keep the feed current.
            isLoading = false
            do { try await refresh() } catch { message = sections.isEmpty ? "Content is temporarily unavailable. Please try again." : nil }
            return
        }
        isLoading = sections.isEmpty
        do {
            try await refresh()
            message = nil
        } catch {
            message = sections.isEmpty ? "Couldn't load content. Check your connection and try again." : nil
        }
        isLoading = false
    }

    private func refresh() async throws {
        let payload = try await Self.invoke { sparkbox_home() }
        let decoded = try JSONDecoder().decode([FlixoraHomeSection].self, from: payload)
        sections = decoded.filter { !$0.items.isEmpty }
        if let data = try? JSONEncoder().encode(sections) {
            UserDefaults.standard.set(data, forKey: cacheKey)
        }
    }

    func suggest(_ query: String) async {
        let value = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { suggestions = []; return }
        do {
            let payload = try await Self.invoke { value.withCString { sparkbox_suggest($0) } }
            suggestions = (try JSONDecoder().decode([String].self, from: payload)).prefix(7).map { $0 }
        } catch {
            suggestions = []
        }
    }

    func search(_ query: String) async {
        let value = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { searchResults = []; return }
        isSearching = true
        defer { isSearching = false }
        do {
            let payload = try await Self.invoke { value.withCString { sparkbox_search($0, 1, 30) } }
            let object = try JSONSerialization.jsonObject(with: payload) as? [String: Any]
            guard let data = object?["items"] else { throw HomeCoreError.invalidResponse }
            let encoded = try JSONSerialization.data(withJSONObject: data)
            searchResults = try JSONDecoder().decode([FlixoraHomeMedia].self, from: encoded)
            suggestions = []
        } catch {
            searchResults = []
            message = "Search is temporarily unavailable. Please try again."
        }
    }

    private enum HomeCoreError: Error { case invalidResponse }

    private static func invoke(_ operation: @escaping () -> UnsafeMutablePointer<CChar>?) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                guard let pointer = operation() else {
                    continuation.resume(throwing: HomeCoreError.invalidResponse)
                    return
                }
                let response = String(cString: pointer)
                sparkbox_free_string(pointer)
                guard let bytes = response.data(using: .utf8),
                      let envelope = try? JSONSerialization.jsonObject(with: bytes) as? [String: Any],
                      (envelope["ok"] as? Bool) == true,
                      let payload = envelope["data"] else {
                    continuation.resume(throwing: HomeCoreError.invalidResponse)
                    return
                }
                do {
                    let data = try JSONSerialization.data(withJSONObject: payload)
                    continuation.resume(returning: data)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}

struct LiveHomeView: View {
    @StateObject private var store = FlixoraHomeStore()
    @State private var searchText = ""
    @State private var selectedCategory: HomeCategory = .all
    @State private var heroIndex = 0
    @State private var selectedMedia: FlixoraHomeMedia?
    @AppStorage("flixora.ios.saved.media.ids") private var savedIDsStorage = ""

    private var savedIDs: Set<String> {
        Set(savedIDsStorage.split(separator: "|").map(String.init))
    }

    private var heroItems: [FlixoraHomeMedia] {
        let featured = store.sections.filter { section in section.ranked || ["trending", "popular", "featured", "hot", "top"].contains { keyword in section.title.localizedCaseInsensitiveContains(keyword) } }
        let all = store.sections.filter(\.isBanner).flatMap(\.items) + featured.flatMap(\.items) + store.sections.flatMap(\.items)
        var seen = Set<String>()
        return all.filter { !$0.backdrop.isEmpty && seen.insert($0.id).inserted }
    }

    private var visibleSections: [FlixoraHomeSection] {
        store.sections.compactMap { section in
            guard !section.isBanner else { return nil }
            let items = section.items.filter { selectedCategory.matches($0, sectionTitle: section.title) }
            guard !items.isEmpty else { return nil }
            return FlixoraHomeSection(title: section.title, items: items, ranked: section.ranked, isBanner: section.isBanner)
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                header
                searchBox.padding(.top, 13)
                categoryStrip.padding(.top, 17)
                if !searchText.isEmpty {
                    searchPanel.padding(.top, 12)
                } else {
                    heroSection.padding(.top, 8)
                    if !store.message.isNilOrEmpty && store.sections.isEmpty {
                        emptyState.padding(.top, 25)
                    }
                    if visibleSections.isEmpty && !store.isLoading && !store.sections.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "rectangle.stack")
                                .font(.system(size: 25, weight: .light))
                                .foregroundStyle(FlixoraTheme.gold)
                            Text("No \(selectedCategory.rawValue) available")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.white)
                            Text("Try another category or check back later.")
                                .font(.system(size: 11))
                                .foregroundStyle(FlixoraTheme.muted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 34)
                    }
                    ForEach(visibleSections) { section in
                        contentSection(section).padding(.top, 22)
                    }
                    if store.isLoading && store.sections.isEmpty {
                        ProgressView().tint(FlixoraTheme.gold).frame(maxWidth: .infinity).padding(.top, 30)
                    }
                    if let message = store.message, store.sections.isEmpty {
                        Text(message).font(.system(size: 12)).foregroundStyle(FlixoraTheme.muted)
                            .multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.horizontal, 24).padding(.top, 10)
                        Button("Try again") { Task { await store.load() } }
                            .font(.system(size: 13, weight: .semibold)).foregroundStyle(FlixoraTheme.paleGold)
                            .frame(maxWidth: .infinity).padding(.top, 8)
                    }
                }
            }
            .padding(.bottom, 24)
        }
        .background(FlixoraTheme.background)
        .task { await store.load() }
        .refreshable { await store.load() }
        .task(id: searchText) {
            guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            try? await Task.sleep(nanoseconds: 280_000_000)
            guard !Task.isCancelled else { return }
            await store.suggest(searchText)
        }
        .task(id: heroItems.map(\.id)) {
            guard heroItems.count > 1 else { heroIndex = 0; return }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 8_000_000_000)
                guard !Task.isCancelled else { return }
                withAnimation(.easeInOut(duration: 0.55)) { heroIndex = (heroIndex + 1) % heroItems.count }
            }
        }
        .sheet(item: $selectedMedia) { media in
            MediaInfoSheet(media: media, isSaved: savedIDs.contains(media.id), onSave: { toggleSaved(media) })
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Text("FLIXORA")
                .font(.system(size: 23, weight: .black, design: .rounded))
                .tracking(1.2)
                .foregroundStyle(FlixoraTheme.gradient)
            Spacer()
            Image(systemName: "bell")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(FlixoraTheme.surface, in: Circle())
        }
        .padding(.horizontal, 17)
        .padding(.top, 10)
    }

    private var searchBox: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(FlixoraTheme.gold)
            TextField("Search movies, series, anime...", text: $searchText)
                .font(.system(size: 13))
                .tint(FlixoraTheme.gold)
                .submitLabel(.search)
                .onSubmit { Task { await store.search(searchText) } }
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                    Task { await store.search("") }
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(FlixoraTheme.muted)
                }
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 47)
        .background(FlixoraTheme.surface, in: Capsule())
        .padding(.horizontal, 16)
    }

    private var categoryStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 9) {
                ForEach(HomeCategory.allCases) { category in
                    HomeCategoryChip(
                        category: category,
                        isSelected: selectedCategory == category,
                        action: { withAnimation(.easeInOut(duration: 0.2)) { selectedCategory = category } }
                    )
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var heroSection: some View {
        Group {
            if let media = heroItems[safe: heroIndex] {
                ZStack(alignment: .bottom) {
                    AsyncImage(url: URL(string: media.backdrop)) { phase in
                        switch phase {
                        case .success(let image): image.resizable().scaledToFill()
                        case .failure: Rectangle().fill(FlixoraTheme.surface)
                        case .empty: Rectangle().fill(FlixoraTheme.elevated).overlay(ProgressView().tint(FlixoraTheme.gold))
                        @unknown default: Rectangle().fill(FlixoraTheme.surface)
                        }
                    }
                    .frame(maxWidth: .infinity).frame(height: 500).clipped()
                    LinearGradient(stops: [
                        .init(color: .black.opacity(0.02), location: 0),
                        .init(color: .black.opacity(0.12), location: 0.35),
                        .init(color: .black.opacity(0.65), location: 0.62),
                        .init(color: .black.opacity(0.98), location: 0.86),
                        .init(color: FlixoraTheme.background, location: 1)
                    ], startPoint: .top, endPoint: .bottom)
                    VStack(spacing: 10) {
                        Text(media.title.uppercased())
                            .font(.system(size: 27, weight: .black))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                        HStack(spacing: 7) {
                            Text("RELEASED").fontWeight(.semibold)
                            if !media.rating.isEmpty {
                                Text("★ \(media.rating)").foregroundStyle(FlixoraTheme.paleGold).fontWeight(.bold)
                            }
                            Text([media.typeLabel, media.year, media.genre].filter { !$0.isEmpty }.joined(separator: "  |  "))
                                .lineLimit(1).truncationMode(.tail)
                        }
                        .font(.system(size: 10))
                        .foregroundStyle(.white)
                        if !media.description.isEmpty {
                            Text(media.description)
                                .font(.system(size: 11)).lineSpacing(3)
                                .foregroundStyle(.white.opacity(0.9))
                                .multilineTextAlignment(.center).lineLimit(3)
                        }
                        HStack(spacing: 12) {
                            Button { selectedMedia = media } label: {
                                Label("Details", systemImage: "info.circle.fill")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(.black)
                                    .padding(.horizontal, 20).padding(.vertical, 11)
                                    .background(FlixoraTheme.gradient, in: Capsule())
                            }
                            Button { toggleSaved(media) } label: {
                                Image(systemName: savedIDs.contains(media.id) ? "bookmark.fill" : "bookmark")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(savedIDs.contains(media.id) ? FlixoraTheme.paleGold : .white)
                                    .frame(width: 40, height: 40)
                                    .background(.black.opacity(0.35), in: Circle())
                                    .overlay(Circle().stroke(savedIDs.contains(media.id) ? FlixoraTheme.gold : .white.opacity(0.8), lineWidth: 1))
                            }
                            Button { selectedMedia = media } label: {
                                Image(systemName: "ellipsis")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 40, height: 40)
                                    .background(.black.opacity(0.35), in: Circle())
                                    .overlay(Circle().stroke(.white.opacity(0.8), lineWidth: 1))
                            }
                        }
                        if heroItems.count > 1 {
                            HStack(spacing: 6) {
                                ForEach(heroItems.indices, id: \.self) { index in
                                    Capsule().fill(index == heroIndex ? Color.white : Color.white.opacity(0.38))
                                        .frame(width: index == heroIndex ? 22 : 6, height: 5)
                                        .contentShape(Rectangle())
                                        .onTapGesture { withAnimation { heroIndex = index } }
                                }
                            }.padding(.top, 2)
                        }
                    }
                    .padding(.horizontal, 26).padding(.bottom, 24)
                }
                .frame(height: 500)
                .clipped()
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 25).onEnded { value in
                    guard heroItems.count > 1 else { return }
                    if value.translation.width < -40 { withAnimation { heroIndex = (heroIndex + 1) % heroItems.count } }
                    if value.translation.width > 40 { withAnimation { heroIndex = (heroIndex - 1 + heroItems.count) % heroItems.count } }
                })
            } else if store.isLoading {
                Rectangle().fill(FlixoraTheme.surface)
                    .frame(height: 280)
                    .overlay(ProgressView("Loading FLIXORA").tint(FlixoraTheme.gold).foregroundStyle(.white))
                    .padding(.horizontal, 16).padding(.top, 12)
            }
        }
    }

    private func contentSection(_ section: FlixoraHomeSection) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(section.title).font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                Spacer()
                if section.ranked {
                    Text("TOP PICKS").font(.system(size: 9, weight: .bold)).tracking(1).foregroundStyle(FlixoraTheme.paleGold)
                }
            }.padding(.horizontal, 17)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(Array(section.items.enumerated()), id: \.element.id) { index, media in
                        Button { selectedMedia = media } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                ZStack(alignment: .topLeading) {
                                    AsyncImage(url: URL(string: media.cover)) { phase in
                                        switch phase {
                                        case .success(let image): image.resizable().scaledToFill()
                                        case .failure: Rectangle().fill(FlixoraTheme.elevated).overlay(Image(systemName: "film").foregroundStyle(FlixoraTheme.muted))
                                        case .empty: Rectangle().fill(FlixoraTheme.elevated).overlay(ProgressView().tint(FlixoraTheme.gold))
                                        @unknown default: Rectangle().fill(FlixoraTheme.elevated)
                                        }
                                    }
                                    .frame(width: 116, height: 166).clipShape(RoundedRectangle(cornerRadius: 11))
                                    if section.ranked {
                                        Text("\(index + 1)").font(.system(size: 18, weight: .black))
                                            .foregroundStyle(FlixoraTheme.paleGold)
                                            .padding(7).shadow(color: .black, radius: 4)
                                    }
                                    if savedIDs.contains(media.id) {
                                        Image(systemName: "bookmark.fill").font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(FlixoraTheme.paleGold).padding(7)
                                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                                    }
                                }
                                Text(media.title).font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(.white).lineLimit(2).multilineTextAlignment(.leading)
                                    HStack(spacing: 5) {
                                        if !media.rating.isEmpty {
                                            Text("★ \(media.rating)").foregroundStyle(FlixoraTheme.paleGold)
                                        }
                                        Text(media.year).foregroundStyle(FlixoraTheme.muted)
                                    }.font(.system(size: 9, weight: .medium))
                            }
                            .frame(width: 116, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 17)
            }
        }
    }

    private var searchPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !store.suggestions.isEmpty && store.searchResults.isEmpty {
                Text("Suggestions").font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                ForEach(store.suggestions, id: \.self) { suggestion in
                    Button {
                        searchText = suggestion
                        Task { await store.search(suggestion) }
                    } label: {
                        HStack {
                            Image(systemName: "magnifyingglass").foregroundStyle(FlixoraTheme.gold)
                            Text(suggestion).foregroundStyle(.white)
                            Spacer()
                            Image(systemName: "arrow.up.left").foregroundStyle(FlixoraTheme.muted)
                        }.padding(.vertical, 7)
                    }.buttonStyle(.plain)
                }
            }
            HStack {
                Text("Search results").font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                Spacer()
                Button("Search") { Task { await store.search(searchText) } }
                    .font(.system(size: 12, weight: .semibold)).foregroundStyle(FlixoraTheme.paleGold)
            }
            if store.isSearching {
                ProgressView().tint(FlixoraTheme.gold).frame(maxWidth: .infinity).padding()
            } else if !store.searchResults.isEmpty {
                LazyVStack(spacing: 12) {
                    ForEach(store.searchResults) { media in
                        Button { selectedMedia = media } label: {
                            HStack(spacing: 12) {
                                AsyncImage(url: URL(string: media.cover)) { image in image.resizable().scaledToFill() } placeholder: {
                                    Rectangle().fill(FlixoraTheme.elevated).overlay(Image(systemName: "film").foregroundStyle(FlixoraTheme.muted))
                                }
                                .frame(width: 66, height: 92).clipShape(RoundedRectangle(cornerRadius: 9))
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(media.title).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                                    Text([media.typeLabel, media.year, media.genre].filter { !$0.isEmpty }.joined(separator: " • "))
                                        .font(.system(size: 10)).foregroundStyle(FlixoraTheme.muted).lineLimit(1)
                                    if !media.rating.isEmpty { Text("★ \(media.rating)").font(.system(size: 10, weight: .bold)).foregroundStyle(FlixoraTheme.paleGold) }
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(FlixoraTheme.gold)
                            }
                        }.buttonStyle(.plain)
                    }
                }
            } else if !store.isSearching && store.suggestions.isEmpty {
                Text("Type to search the FLIXORA catalogue.").font(.system(size: 12)).foregroundStyle(FlixoraTheme.muted)
            }
        }
        .padding(.horizontal, 18)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "wifi.slash").font(.system(size: 28)).foregroundStyle(FlixoraTheme.gold)
            Text("Content is unavailable").font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
            Text("Connect to the internet and try again.").font(.system(size: 11)).foregroundStyle(FlixoraTheme.muted)
        }.frame(maxWidth: .infinity).padding(.vertical, 24)
    }

    private func toggleSaved(_ media: FlixoraHomeMedia) {
        var ids = savedIDs
        if ids.contains(media.id) { ids.remove(media.id) } else { ids.insert(media.id) }
        savedIDsStorage = ids.sorted().joined(separator: "|")
    }
}

private struct HomeCategoryChip: View {
    let category: HomeCategory
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(category.rawValue)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(isSelected ? Color.black : Color.white.opacity(0.86))
                .padding(.horizontal, 15)
                .padding(.vertical, 9)
                .background {
                    if isSelected {
                        Capsule().fill(FlixoraTheme.goldGradient)
                    } else {
                        Capsule().fill(Color.white.opacity(0.07))
                    }
                }
        }
        .buttonStyle(.plain)
    }
}

private struct MediaInfoSheet: View {
    let media: FlixoraHomeMedia
    let isSaved: Bool
    let onSave: () -> Void

    var body: some View {
        ZStack {
            FlixoraTheme.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    AsyncImage(url: URL(string: media.backdrop.isEmpty ? media.cover : media.backdrop)) { image in
                        image.resizable().scaledToFill()
                    } placeholder: { Rectangle().fill(FlixoraTheme.surface) }
                    .frame(height: 210).clipped()
                    Text(media.title).font(.system(size: 22, weight: .bold)).foregroundStyle(.white)
                    HStack(spacing: 8) {
                        Text(media.typeLabel)
                        if !media.year.isEmpty { Text(media.year) }
                        if !media.rating.isEmpty { Text("★ \(media.rating)").foregroundStyle(FlixoraTheme.paleGold) }
                    }.font(.system(size: 11, weight: .medium)).foregroundStyle(FlixoraTheme.muted)
                    if !media.genre.isEmpty { Text(media.genre).font(.system(size: 12)).foregroundStyle(FlixoraTheme.paleGold) }
                    if !media.description.isEmpty {
                        Text(media.description).font(.system(size: 13)).lineSpacing(4).foregroundStyle(.white.opacity(0.85))
                    }
                    Button(action: onSave) {
                        Label(isSaved ? "Remove from Saved" : "Add to Saved", systemImage: isSaved ? "bookmark.slash" : "bookmark")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.black).frame(maxWidth: .infinity).padding(13)
                            .background(FlixoraTheme.gradient, in: Capsule())
                    }
                }.padding(18)
            }
        }
        .preferredColorScheme(.dark)
    }
}

private extension Optional where Wrapped == String {
    var isNilOrEmpty: Bool { self?.isEmpty ?? true }
}

private extension Collection {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
