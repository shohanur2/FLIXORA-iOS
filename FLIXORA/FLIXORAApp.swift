import SwiftUI
import AVKit

@main
struct FLIXORAApp: App {
    var body: some Scene {
        WindowGroup {
            RootTabView()
                .preferredColorScheme(.dark)
        }
    }
}

enum FlixoraTheme {
    static let background = Color(red: 0.025, green: 0.025, blue: 0.025)
    static let surface = Color(red: 0.085, green: 0.085, blue: 0.085)
    static let elevated = Color(red: 0.12, green: 0.12, blue: 0.12)
    static let gold = Color(red: 0.84, green: 0.68, blue: 0.27)
    static let paleGold = Color(red: 1.0, green: 0.88, blue: 0.58)
    static let muted = Color.white.opacity(0.58)
    static let gradient = LinearGradient(colors: [paleGold, gold, Color(red: 0.62, green: 0.43, blue: 0.12)], startPoint: .topLeading, endPoint: .bottomTrailing)
}

enum FlixoraTab: String, CaseIterable, Identifiable {
    case home = "Home"
    case browser = "Browser"
    case saved = "Saved"
    case downloads = "Downloads"
    case me = "Me"

    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .home: "house.fill"
        case .browser: "safari"
        case .saved: "bookmark.fill"
        case .downloads: "arrow.down.circle.fill"
        case .me: "person.crop.circle.fill"
        }
    }
}

struct RootTabView: View {
    @State private var selectedTab: FlixoraTab = .home

    var body: some View {
        ZStack {
            FlixoraTheme.background.ignoresSafeArea()
            Group {
                switch selectedTab {
                case .home: LiveHomeView()
                case .browser: BrowserView()
                case .saved: LibraryView(title: "Saved", subtitle: "Your saved movies and series", symbol: "bookmark")
                case .downloads: LibraryView(title: "Downloads", subtitle: "Watch your downloaded videos offline", symbol: "arrow.down.circle")
                case .me: ProfileView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            HStack(spacing: 3) {
                ForEach(FlixoraTab.allCases) { tab in
                    Button {
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.76)) { selectedTab = tab }
                    } label: {
                        VStack(spacing: 5) {
                            Image(systemName: tab.symbol)
                                .font(.system(size: 18, weight: .semibold))
                                .frame(height: 21)
                            Text(tab.rawValue)
                                .font(.system(size: 10, weight: selectedTab == tab ? .semibold : .medium))
                        }
                        .foregroundStyle(selectedTab == tab ? FlixoraTheme.paleGold : Color.white.opacity(0.68))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background {
                            if selectedTab == tab {
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(FlixoraTheme.gold.opacity(0.14))
                                    .overlay(alignment: .top) {
                                        Capsule().fill(FlixoraTheme.gradient).frame(width: 22, height: 2)
                                    }
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.07), lineWidth: 0.7))
            .padding(.horizontal, 16)
            .padding(.top, 7)
            .padding(.bottom, 4)
            .background(LinearGradient(colors: [FlixoraTheme.background.opacity(0), FlixoraTheme.background.opacity(0.92)], startPoint: .top, endPoint: .bottom))
        }
        .tint(FlixoraTheme.gold)
    }
}

struct HomeView: View {
    @State private var searchText = ""
    private let categories = ["Movies", "Anime", "Web Series", "Drama", "TV Shows"]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 23) {
                header
                searchBar
                categorySelector
                heroPanel
                sectionHeading("Trending Now", action: "See all")
                posterRow
                sectionHeading("Popular Movies", action: "See all")
                posterRow
                sectionHeading("Web Series", action: "See all")
                posterRow
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 22)
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Text("FLIXORA")
                .font(.system(size: 25, weight: .black, design: .rounded))
                .tracking(1.4)
                .foregroundStyle(FlixoraTheme.gradient)
            Spacer()
            Image(systemName: "bell")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(FlixoraTheme.surface, in: Circle())
        }
        .padding(.top, 8)
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(FlixoraTheme.gold)
            TextField("Searching Flixora", text: $searchText)
                .font(.system(size: 14))
                .tint(FlixoraTheme.gold)
            if !searchText.isEmpty {
                Button { searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(FlixoraTheme.muted)
                }
            }
        }
        .padding(.horizontal, 15)
        .frame(height: 48)
        .background(FlixoraTheme.surface, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 15).stroke(Color.white.opacity(0.055), lineWidth: 1))
    }

    private var categorySelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 9) {
                ForEach(categories, id: \.self) { category in
                    categoryChip(category)
                }
            }
        }
    }

    private func categoryChip(_ category: String) -> some View {
        let isSelected = category == "Movies"
        return Text(category)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(isSelected ? FlixoraTheme.background : Color.white.opacity(0.82))
            .padding(.horizontal, 15)
            .padding(.vertical, 9)
            .background(isSelected ? FlixoraTheme.gradient : LinearGradient(colors: [FlixoraTheme.surface, FlixoraTheme.surface], startPoint: .leading, endPoint: .trailing), in: Capsule())
    }

    private var heroPanel: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 25, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.25, green: 0.20, blue: 0.12), Color(red: 0.10, green: 0.09, blue: 0.07), FlixoraTheme.surface], startPoint: .topTrailing, endPoint: .bottomLeading))
            Circle()
                .fill(FlixoraTheme.gold.opacity(0.16))
                .frame(width: 210, height: 210)
                .blur(radius: 35)
                .offset(x: 145, y: -65)
            heroContent
        }
        .frame(height: 330)
        .clipShape(RoundedRectangle(cornerRadius: 25, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 25).stroke(FlixoraTheme.gold.opacity(0.22), lineWidth: 0.8))
    }

    private var heroContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("FLIXORA ORIGINAL")
                .font(.system(size: 9, weight: .bold))
                .tracking(2.1)
                .foregroundStyle(FlixoraTheme.paleGold)
            Text("Your next\\nfavorite story.")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text("Movies • Series • Anime")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.66))
            HStack(spacing: 10) {
                Label("Watch Now", systemImage: "play.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(FlixoraTheme.background)
                    .padding(.horizontal, 15)
                    .padding(.vertical, 11)
                    .background(FlixoraTheme.gradient, in: Capsule())
                Label("Info", systemImage: "info.circle")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.10), in: Capsule())
            }
            .padding(.top, 3)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
    }

    private func sectionHeading(_ title: String, action: String) -> some View {
        HStack {
            Text(title).font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
            Spacer()
            Text(action).font(.system(size: 11, weight: .semibold)).foregroundStyle(FlixoraTheme.paleGold)
        }
    }

    private var posterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(0..<5, id: \.self) { index in
                    posterPlaceholder(index: index)
                }
            }
        }
    }

    private func posterPlaceholder(index: Int) -> some View {
        RoundedRectangle(cornerRadius: 13, style: .continuous)
            .fill(LinearGradient(colors: [FlixoraTheme.elevated, Color(red: 0.16 + Double(index) * 0.012, green: 0.13, blue: 0.09)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay(alignment: .bottomLeading) {
                Text("Coming soon")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white.opacity(0.65))
                    .padding(9)
            }
            .frame(width: 116, height: 166)
    }
}

struct BrowserView: View {
    @State private var searchText = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Browse").font(.system(size: 28, weight: .bold)).foregroundStyle(.white)
            HStack {
                Image(systemName: "magnifyingglass").foregroundStyle(FlixoraTheme.gold)
                TextField("Search movies, series and anime", text: $searchText).tint(FlixoraTheme.gold)
            }
            .padding(14).background(FlixoraTheme.surface, in: RoundedRectangle(cornerRadius: 14))
            ForEach(["Movies", "Anime", "Web Series", "Drama", "TV Shows", "Bangla", "Hindi", "English"], id: \.self) { item in
                HStack {
                    Text(item).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundStyle(FlixoraTheme.gold)
                }
                .padding(16).background(FlixoraTheme.surface, in: RoundedRectangle(cornerRadius: 13))
            }
            Spacer()
        }
        .padding(20).padding(.top, 10)
    }
}

struct LibraryView: View {
    let title: String
    let subtitle: String
    let symbol: String
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: symbol).font(.system(size: 40, weight: .light)).foregroundStyle(FlixoraTheme.gradient)
            Text(title).font(.system(size: 27, weight: .bold)).foregroundStyle(.white)
            Text(subtitle).font(.system(size: 13)).foregroundStyle(FlixoraTheme.muted)
            Text("Your library will appear here")
                .font(.system(size: 12)).foregroundStyle(FlixoraTheme.muted)
                .padding(.top, 18)
            Spacer()
        }
        .padding(.top, 90).padding(.horizontal, 20)
    }
}

struct ProfileView: View {
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                Text("Me").font(.system(size: 28, weight: .bold)).foregroundStyle(.white)
                HStack(spacing: 14) {
                    Circle().fill(FlixoraTheme.elevated).frame(width: 66, height: 66)
                        .overlay(Image(systemName: "person.fill").font(.system(size: 25)).foregroundStyle(FlixoraTheme.paleGold))
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Flixora world").font(.system(size: 18, weight: .bold)).foregroundStyle(FlixoraTheme.gradient)
                        Text("Welcome to FLIXORA").font(.system(size: 12)).foregroundStyle(FlixoraTheme.muted)
                    }
                }
                .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .background(FlixoraTheme.surface, in: RoundedRectangle(cornerRadius: 18))
                ForEach(["Watch History", "My List", "Settings", "Study Mode", "Feedback", "About FLIXORA"], id: \.self) { item in
                    HStack {
                        Text(item).font(.system(size: 14, weight: .medium)).foregroundStyle(.white)
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).foregroundStyle(FlixoraTheme.gold)
                    }
                    .padding(16).background(FlixoraTheme.surface, in: RoundedRectangle(cornerRadius: 13))
                }
            }
            .padding(20).padding(.top, 10)
        }
    }
}