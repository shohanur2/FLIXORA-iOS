import SwiftUI

@main
struct FLIXORAApp: App {
    var body: some Scene {
        WindowGroup {
            RootTabView()
                .preferredColorScheme(.dark)
                .tint(FlixoraTheme.gold)
        }
    }
}

enum FlixoraTheme {
    static let background = Color(red: 0.018, green: 0.019, blue: 0.022)
    static let gold = Color(red: 0.91, green: 0.73, blue: 0.34)
    static let paleGold = Color(red: 1.0, green: 0.88, blue: 0.62)
    static let muted = Color.white.opacity(0.58)
    static let glassStroke = Color.white.opacity(0.13)
    static let goldGradient = LinearGradient(colors: [paleGold, gold, Color(red: 0.59, green: 0.39, blue: 0.12)], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let gradient = goldGradient
    static let surface = Color.white.opacity(0.07)
    static let elevated = Color.white.opacity(0.11)
}

enum FlixoraTab: String, CaseIterable, Identifiable {
    case home = "Home", browser = "Browser", saved = "Saved", downloads = "Downloads", me = "Me"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .home: "house.fill"
        case .browser: "safari"
        case .saved: "bookmark"
        case .downloads: "arrow.down.to.line"
        case .me: "person.crop.circle"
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
                case .downloads: LibraryView(title: "Downloads", subtitle: "Your offline collection", symbol: "arrow.down.to.line")
                case .me: ProfileView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            LiquidGlassTabBar(selection: $selectedTab)
                .padding(.horizontal, 15)
                .padding(.top, 7)
                .padding(.bottom, 3)
        }
    }
}

struct LiquidGlassTabBar: View {
    @Binding var selection: FlixoraTab
    var body: some View {
        HStack(spacing: 3) {
            ForEach(FlixoraTab.allCases) { tab in
                let active = selection == tab
                Button {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.76)) { selection = tab }
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: tab.symbol)
                            .font(.system(size: 18, weight: active ? .semibold : .regular))
                            .symbolRenderingMode(.hierarchical)
                            .frame(height: 21)
                        Text(tab.rawValue).font(.system(size: 10, weight: active ? .semibold : .medium))
                    }
                    .foregroundStyle(active ? FlixoraTheme.paleGold : Color.white.opacity(0.72))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background {
                        if active {
                            RoundedRectangle(cornerRadius: 17, style: .continuous)
                                .fill(FlixoraTheme.gold.opacity(0.16))
                                .overlay(alignment: .top) {
                                    Capsule().fill(FlixoraTheme.goldGradient).frame(width: 23, height: 2)
                                }
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(FlixoraTheme.glassStroke, lineWidth: 0.8))
        .shadow(color: .black.opacity(0.34), radius: 22, x: 0, y: 8)
    }
}

struct HomeView: View {
    @State private var selectedCategory = "For You"
    @State private var isSearchPresented = false
    private let categories = ["For You", "Movies", "Anime", "Series", "Drama", "TV Shows"]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 25) {
                header
                searchField
                categoryRail
                welcomeFeature
                feedStatus
            }
            .padding(.horizontal, 19)
            .padding(.top, 9)
            .padding(.bottom, 28)
        }
        .sheet(isPresented: $isSearchPresented) {
            SearchSheet()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .preferredColorScheme(.dark)
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("FLIXORA")
                    .font(.system(size: 25, weight: .black, design: .rounded))
                    .tracking(1.8)
                    .foregroundStyle(FlixoraTheme.goldGradient)
                Text("ENTERTAINMENT, REIMAGINED")
                    .font(.system(size: 8, weight: .semibold, design: .rounded))
                    .tracking(2)
                    .foregroundStyle(FlixoraTheme.muted)
            }
            Spacer()
            Button {} label: {
                Image(systemName: "bell")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(.white.opacity(0.9))
                    .frame(width: 43, height: 43)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(Circle().stroke(FlixoraTheme.glassStroke, lineWidth: 0.8))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Notifications")
        }
    }

    private var searchField: some View {
        Button { isSearchPresented = true } label: {
            HStack(spacing: 11) {
                Image(systemName: "magnifyingglass").font(.system(size: 16, weight: .medium)).foregroundStyle(FlixoraTheme.paleGold)
                Text("Search movies, series and anime").font(.system(size: 14)).foregroundStyle(.white.opacity(0.57))
                Spacer()
                Image(systemName: "slider.horizontal.3").font(.system(size: 15, weight: .medium)).foregroundStyle(.white.opacity(0.62))
            }
            .padding(.horizontal, 16)
            .frame(height: 53)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).stroke(FlixoraTheme.glassStroke, lineWidth: 0.8))
        }
        .buttonStyle(.plain)
    }

    private var categoryRail: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 9) {
                ForEach(categories, id: \.self) { category in
                    let active = selectedCategory == category
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { selectedCategory = category }
                    } label: {
                        Text(category)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(active ? Color.black : Color.white.opacity(0.82))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background {
                                if active {
                                    Capsule().fill(FlixoraTheme.goldGradient)
                                } else {
                                    Capsule().fill(.ultraThinMaterial)
                                        .overlay(Capsule().stroke(FlixoraTheme.glassStroke, lineWidth: 0.7))
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 1)
        }
    }

    private var welcomeFeature: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 29, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.19, green: 0.15, blue: 0.09), Color(red: 0.075, green: 0.067, blue: 0.052), Color(red: 0.035, green: 0.035, blue: 0.035)], startPoint: .topTrailing, endPoint: .bottomLeading))
            GeometryReader { proxy in
                Circle().fill(FlixoraTheme.gold.opacity(0.19)).frame(width: 205, height: 205).blur(radius: 55)
                    .position(x: proxy.size.width * 0.88, y: proxy.size.height * 0.12)
                Circle().stroke(FlixoraTheme.gold.opacity(0.13), lineWidth: 1).frame(width: 205, height: 205)
                    .position(x: proxy.size.width * 0.94, y: proxy.size.height * 0.22)
                Circle().stroke(Color.white.opacity(0.07), lineWidth: 1).frame(width: 270, height: 270)
                    .position(x: proxy.size.width * 0.94, y: proxy.size.height * 0.22)
            }
            .clipShape(RoundedRectangle(cornerRadius: 29, style: .continuous))
            VStack(alignment: .leading, spacing: 13) {
                Label("THE WORLD OF FLIXORA", systemImage: "sparkles")
                    .font(.system(size: 9, weight: .bold)).tracking(2.1).foregroundStyle(FlixoraTheme.paleGold)
                Text("Every story.\nOne destination.")
                    .font(.system(size: 32, weight: .bold, design: .rounded)).tracking(-0.7)
                    .foregroundStyle(.white).fixedSize(horizontal: false, vertical: true)
                Text("Discover movies, series and anime in one place.")
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.66))
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    Image(systemName: "play.fill").font(.system(size: 10, weight: .bold))
                    Text("Explore FLIXORA").font(.system(size: 12, weight: .bold))
                }
                .foregroundStyle(Color.black).padding(.horizontal, 16).padding(.vertical, 11)
                .background(FlixoraTheme.goldGradient, in: Capsule()).padding(.top, 3)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            .padding(22)
        }
        .frame(height: 315)
        .overlay(RoundedRectangle(cornerRadius: 29, style: .continuous).stroke(FlixoraTheme.gold.opacity(0.24), lineWidth: 0.8))
        .shadow(color: FlixoraTheme.gold.opacity(0.07), radius: 24, x: 0, y: 10)
    }

    private var feedStatus: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Discover").font(.system(size: 19, weight: .bold, design: .rounded)).foregroundStyle(.white)
                Spacer()
                Text(selectedCategory.uppercased()).font(.system(size: 9, weight: .bold)).tracking(1.3).foregroundStyle(FlixoraTheme.paleGold)
            }
            HStack(spacing: 12) {
                Image(systemName: "rectangle.stack").font(.system(size: 18, weight: .medium))
                    .foregroundStyle(FlixoraTheme.paleGold).frame(width: 43, height: 43)
                    .background(FlixoraTheme.gold.opacity(0.12), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Your content feed is being connected").font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.9))
                    Text("Real titles and artwork will appear here when the iOS feed is ready.")
                        .font(.system(size: 10)).foregroundStyle(FlixoraTheme.muted).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(FlixoraTheme.glassStroke, lineWidth: 0.7))
        }
    }
}

struct SearchSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundStyle(FlixoraTheme.paleGold)
                    TextField("Search FLIXORA", text: $query)
                        .textInputAutocapitalization(.never).autocorrectionDisabled().tint(FlixoraTheme.gold)
                }
                .padding(15)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(FlixoraTheme.glassStroke, lineWidth: 0.8))
                if query.isEmpty {
                    Text("Search movies, series and anime").font(.system(size: 13)).foregroundStyle(FlixoraTheme.muted)
                } else {
                    VStack(spacing: 9) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 25, weight: .light))
                            .foregroundStyle(FlixoraTheme.paleGold)
                        Text("No results yet")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                        Text("Search will show matching FLIXORA titles when the catalog connection is ready.")
                            .font(.system(size: 11))
                            .foregroundStyle(FlixoraTheme.muted)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 38)
                }
                Spacer()
            }
            .padding(20)
            .background(FlixoraTheme.background.ignoresSafeArea())
            .navigationTitle("Search").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.foregroundStyle(FlixoraTheme.paleGold)
                }
            }
        }
    }
}

struct BrowserView: View {
    private let groups = [
        ("Movies", "film", "Explore feature films"),
        ("Anime", "sparkles.tv", "Japanese animation"),
        ("Web Series", "tv", "Series and originals"),
        ("Drama", "theatermasks", "Drama collections"),
        ("TV Shows", "play.rectangle", "Television"),
        ("Languages", "captions.bubble", "Browse by language")
    ]
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                screenHeading("Browse", subtitle: "Find something worth watching")
                ForEach(groups, id: \.0) { item in
                    HStack(spacing: 14) {
                        Image(systemName: item.1).font(.system(size: 18, weight: .medium)).foregroundStyle(FlixoraTheme.paleGold)
                            .frame(width: 46, height: 46).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.0).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                            Text(item.2).font(.system(size: 11)).foregroundStyle(FlixoraTheme.muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).foregroundStyle(FlixoraTheme.muted)
                    }
                    .padding(13).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(FlixoraTheme.glassStroke, lineWidth: 0.7))
                }
            }
            .padding(20).padding(.top, 8)
        }
    }
}

struct LibraryView: View {
    let title: String
    let subtitle: String
    let symbol: String
    var body: some View {
        VStack(spacing: 13) {
            Spacer()
            Image(systemName: symbol).font(.system(size: 34, weight: .light)).foregroundStyle(FlixoraTheme.goldGradient)
                .frame(width: 76, height: 76).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(FlixoraTheme.glassStroke, lineWidth: 0.8))
            Text(title).font(.system(size: 25, weight: .bold, design: .rounded)).foregroundStyle(.white)
            Text(subtitle).font(.system(size: 12)).foregroundStyle(FlixoraTheme.muted)
            Text("Nothing here yet").font(.system(size: 11, weight: .medium)).foregroundStyle(FlixoraTheme.muted).padding(.top, 7)
            Spacer()
        }
        .frame(maxWidth: .infinity).padding(.horizontal, 24)
    }
}

struct ProfileView: View {
    private let options = [
        ("Watch History", "clock.arrow.circlepath"), ("My List", "bookmark"),
        ("Settings", "gearshape"), ("Study Mode", "moon.zzz"),
        ("Feedback", "bubble.left"), ("About FLIXORA", "info.circle")
    ]
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                screenHeading("Me", subtitle: "Your FLIXORA space")
                HStack(spacing: 14) {
                    Circle().fill(.ultraThinMaterial).frame(width: 64, height: 64)
                        .overlay(Image(systemName: "person.fill").font(.system(size: 24)).foregroundStyle(FlixoraTheme.paleGold))
                        .overlay(Circle().stroke(FlixoraTheme.glassStroke, lineWidth: 0.8))
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Flixora world").font(.system(size: 18, weight: .bold, design: .rounded)).foregroundStyle(FlixoraTheme.goldGradient)
                        Text("Welcome to FLIXORA").font(.system(size: 11)).foregroundStyle(FlixoraTheme.muted)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).foregroundStyle(FlixoraTheme.muted)
                }
                .padding(16).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 21, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 21).stroke(FlixoraTheme.glassStroke, lineWidth: 0.8))
                VStack(spacing: 0) {
                    ForEach(options, id: \.0) { item in
                        HStack(spacing: 13) {
                            Image(systemName: item.1).font(.system(size: 15, weight: .medium)).foregroundStyle(FlixoraTheme.paleGold).frame(width: 24)
                            Text(item.0).font(.system(size: 13, weight: .medium)).foregroundStyle(.white)
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 10, weight: .bold)).foregroundStyle(FlixoraTheme.muted)
                        }
                        .padding(.vertical, 16)
                        if item.0 != options.last?.0 { Divider().overlay(Color.white.opacity(0.07)) }
                    }
                }
                .padding(.horizontal, 15).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(FlixoraTheme.glassStroke, lineWidth: 0.8))
            }
            .padding(20).padding(.top, 8)
        }
    }
}

private func screenHeading(_ title: String, subtitle: String) -> some View {
    VStack(alignment: .leading, spacing: 5) {
        Text(title).font(.system(size: 28, weight: .bold, design: .rounded)).foregroundStyle(.white)
        Text(subtitle).font(.system(size: 12)).foregroundStyle(FlixoraTheme.muted)
    }
}
