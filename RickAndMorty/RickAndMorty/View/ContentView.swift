import SwiftUI

/// Hosts the searchable character grid with shortcuts to the show catalog and Saved.
///
/// - Author: Stefan Bayne
/// - Since: 2022-11-28
struct ContentView: View {
    private struct SearchRequest: Hashable {
        let filters: CharacterFilters
        let attempt: Int
    }

    private enum DirectoryDestination: Hashable {
        case seasons
        case episodes
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @FocusState private var searching: Bool
    @Namespace private var portraits
    @StateObject private var viewModel: CharacterViewModel
    @State private var path = NavigationPath()
    @State private var filters = CharacterFilters()
    @State private var searchAttempt = 0
    @StateObject private var saved = SavedCharactersViewModel()

    let profileName: String
    let signOut: () -> Void

    init(vm: CharacterViewModel, profileName: String, signOut: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: vm)
        self.profileName = profileName
        self.signOut = signOut
    }

    var body: some View {
        let searchRequest = SearchRequest(filters: filters, attempt: searchAttempt)

        NavigationStack(path: $path) {
            Group {
                switch viewModel.state {
                case .idle, .loading:
                    ProgressView("Loading characters")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                case .loaded(let characters) where characters.isEmpty:
                    noMatchingCharacters
                case .loaded(let characters):
                    directory(characters)
                case .failed:
                    VStack(spacing: 12) {
                        Text("Couldn’t load characters")
                            .font(.headline)
                        Button("Try again") { searchAttempt += 1 }
                        .buttonStyle(.bordered)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                VStack(spacing: 0) {
                    directoryControls
                    if filters.gender != CharacterFilters().gender {
                        Button { filters.gender = CharacterFilters().gender } label: {
                            Label(filters.gender.label, systemImage: "xmark.circle.fill")
                                .font(.subheadline)
                                .frame(minHeight: 44)
                        }
                        .accessibilityHint("Clear gender filter")
                    }
                }
                .background(DirectoryColors.background)
            }
            .background(DirectoryColors.background)
            .navigationTitle("Characters")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: DirectoryDestination.self) { destination in
                switch destination {
                case .seasons:
                    ShowDirectoryView(mode: .seasons, saved: saved)
                case .episodes:
                    ShowDirectoryView(mode: .episodes, saved: saved)
                }
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    showMenu
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    directoryMenu
                    NavigationLink {
                        SavedCharactersView(viewModel: saved)
                    } label: {
                        Label("Saved characters", systemImage: "bookmark")
                    }
                }
            }
        }
        .tint(DirectoryColors.accent)
        .alert("Couldn’t update saved characters", isPresented: $saved.saveFailed) {
            Button("OK", role: .cancel) {}
        }
        .task(id: searchRequest) {
            await viewModel.loadCharacters(matching: searchRequest.filters)
        }
    }

    private var noMatchingCharacters: some View {
        VStack(spacing: 0) {
            DirectoryMessage(
                title: "No matching characters",
                detail: "Try another name or change the gender filter.",
                symbol: "magnifyingglass"
            )
            .fixedSize(horizontal: false, vertical: true)

            if let resetTitle = noResultsResetTitle {
                Button {
                    filters = CharacterFilters()
                } label: {
                    Text(resetTitle)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.bordered)
                .padding(.horizontal, 24)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var noResultsResetTitle: LocalizedStringKey? {
        switch (!filters.name.isEmpty, filters.gender != .all) {
        case (true, true):
            return "Clear search and filter"
        case (true, false):
            return "Clear search"
        case (false, true):
            return "Clear filter"
        case (false, false):
            return nil
        }
    }

    private var showMenu: some View {
        Menu {
            Button("Seasons", systemImage: "rectangle.stack") { open(.seasons) }
            Button("Episodes", systemImage: "play.rectangle") { open(.episodes) }
        } label: {
            Text("Show")
        }
    }

    private var directoryMenu: some View {
        Menu {
            Section("Show links") { resourceLinks }
            Section(profileName) {
                if let project = URL(string: "https://github.com/GetRighhttt/RickAndMortyMVVM") {
                    ShareLink(item: project) { Label("Share app", systemImage: "square.and.arrow.up") }
                }
                Button("Sign out", systemImage: "rectangle.portrait.and.arrow.right", action: signOut)
            }
        } label: {
            Label("Directory", systemImage: "list.bullet")
                .labelStyle(.iconOnly)
        }
    }

    private func open(_ destination: DirectoryDestination) {
        searching = false
        path.append(destination)
    }

    @ViewBuilder
    private var resourceLinks: some View {
        if let videos = URL(string: "https://www.youtube.com/results?search_query=rick+and+morty") {
            Link("YouTube", destination: videos)
        }
        if let website = URL(string: "https://www.adultswim.com/rick-and-morty") {
            Link("Website", destination: website)
        }
        if let adultSwim = URL(string: "https://www.adultswim.com/videos/rick-and-morty") {
            Link("Adult Swim", destination: adultSwim)
        }
    }

    private var directoryControls: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .trailing, spacing: 8))
            : AnyLayout(HStackLayout())

        return layout {
            searchField
            HStack {
                genderFilter
                refreshButton
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .frame(maxWidth: 640)
        .frame(maxWidth: .infinity)
        .background(DirectoryColors.background)
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField(
                "Search characters",
                text: $filters.name,
                prompt: typeSize.isAccessibilitySize ? Text("Search") : Text("Search characters")
            )
            .focused($searching)
            .autocorrectionDisabled()
            .submitLabel(.search)
            if !filters.name.isEmpty {
                Button { filters.name = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.leading, 14)
        .padding(.trailing, filters.name.isEmpty ? 14 : 4)
        .frame(minHeight: 44)
        .background(DirectoryColors.surface, in: Capsule())
    }

    @ViewBuilder
    private var refreshButton: some View {
        if viewModel.searchUpdate == .loading {
            ProgressView()
                .accessibilityLabel("Updating results")
                .frame(minWidth: 44, minHeight: 44)
        } else {
            Button {
                Task { await viewModel.refresh(matching: filters) }
            } label: {
                Group {
                    if viewModel.isRefreshing {
                        ProgressView()
                    } else {
                        Image(systemName: "arrow.clockwise")
                    }
                }
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
            }
            .accessibilityLabel(viewModel.isRefreshing ? "Refreshing characters" : "Refresh characters")
            .disabled(!viewModel.canRefresh(matching: filters))
        }
    }

    private var genderFilter: some View {
        Menu {
            Picker("Gender", selection: $filters.gender) {
                ForEach(CharacterFilters.Gender.allCases) { gender in
                    Text(gender.label).tag(gender)
                }
            }
        } label: {
            Label(filters.gender.label, systemImage: "line.3.horizontal.decrease.circle")
                .font(.subheadline.weight(.medium))
                .labelStyle(.iconOnly)
                .frame(minWidth: 44, minHeight: 44)
                .background(DirectoryColors.softAccent, in: Circle())
        }
        .accessibilityLabel("Gender filter")
        .accessibilityValue(filters.gender.label)
    }

    private func directory(_ characters: [Character]) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                if viewModel.searchUpdate == .failed {
                    VStack(spacing: 8) {
                        Text("Couldn’t update the search. Showing previous results.")
                            .multilineTextAlignment(.center)
                        Button("Retry search") { searchAttempt += 1 }
                            .buttonStyle(.bordered)
                    }
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity)
                } else if viewModel.refreshFailed {
                    VStack(spacing: 8) {
                        Text("Couldn’t refresh characters.")
                        Button("Retry refresh") {
                            Task { await viewModel.refresh(matching: filters) }
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity)
                }
                characterGrid(characters)
                if viewModel.hasNextPage(matching: filters) {
                    if viewModel.isLoadingMore {
                        ProgressView("Loading more characters").padding()
                    } else {
                        VStack(spacing: 6) {
                            if viewModel.appendFailed {
                                Text("Couldn’t load the next page.")
                                    .foregroundStyle(.secondary)
                            }
                            Button(viewModel.appendFailed ? "Retry next page" : "Load more characters") {
                                Task { await viewModel.loadMore(matching: filters) }
                            }
                            .buttonStyle(.bordered)
                        }
                        .padding()
                    }
                }
            }
            .padding(.horizontal, 18)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.immediately)
    }

    private func characterGrid(_ characters: [Character]) -> some View {
        let columns = typeSize.isAccessibilitySize
            ? [GridItem(.flexible())]
            : [GridItem(.adaptive(minimum: 136), spacing: 12, alignment: .top)]

        return LazyVGrid(columns: columns, spacing: 14) {
            ForEach(characters) { character in
                NavigationLink {
                    profile(for: character)
                } label: {
                    if typeSize.isAccessibilitySize {
                        CharacterRow(
                            character: character,
                            portrait: transitionSource(character.thumbnail, id: character.id)
                        )
                        .padding(.horizontal, 13)
                        .background(DirectoryColors.surface, in: RoundedRectangle(cornerRadius: 20))
                        .contentShape(Rectangle())
                    } else {
                        portraitCard(for: character)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.bottom, 14)
    }

    private func portraitCard(for character: Character) -> some View {
        let portrait = CharacterPortrait(imageURL: URL(string: character.image), cornerRadius: 0)
            .aspectRatio(1, contentMode: .fit)

        return VStack(alignment: .leading, spacing: 0) {
            transitionSource(portrait, id: character.id)
            VStack(alignment: .leading, spacing: 5) {
                StatusBadge(status: character.status)
                Text(character.name)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                Text(character.species)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(13)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(DirectoryColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func transitionSource<Portrait: View>(_ portrait: Portrait, id: Character.ID) -> some View {
        if #available(iOS 18, *), !reduceMotion {
            portrait.matchedTransitionSource(id: id, in: portraits)
        } else {
            portrait
        }
    }

    @ViewBuilder
    private func profile(for character: Character) -> some View {
        let profile = CharacterProfile(character: character, saved: saved)
        if #available(iOS 18, *), !reduceMotion {
            profile.navigationTransition(.zoom(sourceID: character.id, in: portraits))
        } else {
            profile
        }
    }
}
