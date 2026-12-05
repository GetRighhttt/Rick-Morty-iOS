import Combine
import Foundation

/// Owns character search, refresh, and pagination for the directory.
///
/// - Author: Stefan Bayne
/// - Since: 2022-11-28
@MainActor
final class CharacterViewModel: ObservableObject {
    enum State {
        case idle
        case loading
        case loaded([Character])
        case failed
    }

    enum SearchUpdate {
        case idle
        case loading
        case failed
    }

    @Published private(set) var state: State = .idle
    @Published private(set) var searchUpdate: SearchUpdate = .idle
    @Published private(set) var isLoadingMore = false
    @Published private(set) var appendFailed = false
    @Published private(set) var refreshFailed = false
    @Published private(set) var isRefreshing = false

    func hasNextPage(matching selection: CharacterFilters) -> Bool {
        nextPage != nil && hasCurrentResults(for: selection)
    }

    func canRefresh(matching selection: CharacterFilters) -> Bool {
        hasCurrentResults(for: selection) && !isRefreshing
    }

    private var displayedFilters: CharacterFilters?
    private var nextPage: URL?
    private var searchID = UUID()
    private let service: CharacterService

    init(service: CharacterService) {
        self.service = service
    }

    func loadCharacters(matching selection: CharacterFilters) async {
        guard !Task.isCancelled else { return }
        let id = UUID()
        let filters = normalized(selection)
        searchID = id
        isLoadingMore = false
        isRefreshing = false
        appendFailed = false
        refreshFailed = false
        if case .loaded(let characters) = state, !characters.isEmpty {
            searchUpdate = .loading
        } else {
            displayedFilters = nil
            nextPage = nil
            searchUpdate = .idle
            state = .loading
        }
        defer {
            if searchID == id, searchUpdate == .loading { searchUpdate = .idle }
        }
        do {
            if !filters.name.isEmpty {
                try await Task.sleep(for: .milliseconds(300))
            }
            let page = try await service.firstPage(matching: filters)
            guard searchID == id, !Task.isCancelled else { return }
            displayedFilters = filters
            nextPage = page.info.next
            state = .loaded(page.results)
        } catch {
            guard searchID == id, !Task.isCancelled else { return }
            if searchUpdate == .loading {
                searchUpdate = .failed
            } else {
                state = .failed
            }
        }
    }

    func refresh(matching selection: CharacterFilters) async {
        guard canRefresh(matching: selection), !Task.isCancelled else { return }
        let id = UUID()
        searchID = id
        isRefreshing = true
        isLoadingMore = false
        refreshFailed = false
        defer {
            if searchID == id { isRefreshing = false }
        }
        do {
            let page = try await service.firstPage(matching: normalized(selection))
            guard searchID == id, !Task.isCancelled else { return }
            nextPage = page.info.next
            appendFailed = false
            state = .loaded(page.results)
        } catch {
            guard searchID == id, !Task.isCancelled else { return }
            refreshFailed = true
        }
    }

    func loadMore(matching selection: CharacterFilters) async {
        guard hasCurrentResults(for: selection), let url = nextPage,
              !isRefreshing, !isLoadingMore, !Task.isCancelled,
              case .loaded(let characters) = state else { return }
        let id = searchID
        isLoadingMore = true
        appendFailed = false
        defer {
            if searchID == id { isLoadingMore = false }
        }
        do {
            let page = try await service.fetchPage(at: url)
            guard searchID == id, !Task.isCancelled else { return }
            var seen = Set(characters.map(\.id))
            let additions = page.results.filter { seen.insert($0.id).inserted }
            nextPage = page.info.next == url ? nil : page.info.next
            state = .loaded(characters + additions)
        } catch {
            if searchID == id, !Task.isCancelled { appendFailed = true }
        }
    }

    private func hasCurrentResults(for selection: CharacterFilters) -> Bool {
        searchUpdate == .idle && displayedFilters == normalized(selection)
    }

    private func normalized(_ selection: CharacterFilters) -> CharacterFilters {
        var filters = selection
        filters.name = filters.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return filters
    }
}
