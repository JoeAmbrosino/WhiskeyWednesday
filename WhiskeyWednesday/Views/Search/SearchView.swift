import SwiftUI
import AVFoundation

struct SearchView: View {
    @StateObject private var viewModel = SearchViewModel()
    @EnvironmentObject var authManager: AuthenticationManager
    @EnvironmentObject var favoritesVM: FavoritesViewModel
    @EnvironmentObject var featuredVM: FeaturedWhiskeyViewModel

    // Local buffer — typing only updates @State (fast), not @Published (triggers full re-render)
    @State private var draftQuery = ""
    @State private var showScanner = false
    @State private var shouldPreloadCamera = false

    // O(1) lookup pre-computed once per favorites change, not per card per render
    private var favorites: [String: FavoriteScotch] {
        Dictionary(favoritesVM.favorites.map { ($0.scotchId, $0) }, uniquingKeysWith: { first, _ in first })
    }

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    // Title
                    VStack(spacing: 4) {
                        Text("Whiskey Wednesday")
                            .font(.largeTitle.bold())
                            .foregroundStyle(AppTheme.accentGradient)
                        Text(viewModel.reviewCount > 0
                             ? "Search from \(viewModel.reviewCount.formatted()) Reviews"
                             : "Search scotch reviews")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    .padding(.top, 8)

                    // Search bar
                    HStack(spacing: 10) {
                        HStack(spacing: 6) {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(draftQuery.isEmpty
                                    ? AppTheme.textSecondary.opacity(0.5)
                                    : AppTheme.accent)
                                .font(.body.weight(.medium))
                                .padding(.leading, 14)
                                .animation(.easeInOut(duration: 0.15), value: draftQuery.isEmpty)

                            // Bound to local @State — no @Published churn on each keystroke
                            TextField("Try \"smoky under 50\"...", text: $draftQuery)
                                .textFieldStyle(.plain)
                                .font(.body)
                                .foregroundColor(AppTheme.textPrimary)
                                .autocorrectionDisabled()
                                .padding(.vertical, 18)
                                .onSubmit { submitSearch() }

                            if !draftQuery.isEmpty {
                                Button {
                                    draftQuery = ""
                                    viewModel.clearResults()
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(AppTheme.textSecondary.opacity(0.6))
                                        .font(.body)
                                }
                                .buttonStyle(.plain)
                                .transition(.scale.combined(with: .opacity))
                            }

                            Rectangle()
                                .fill(AppTheme.border)
                                .frame(width: 1, height: 22)
                                .padding(.horizontal, 4)

                            Button { showScanner = true } label: {
                                Image(systemName: "camera.viewfinder")
                                    .foregroundColor(AppTheme.accent)
                                    .font(.body.weight(.medium))
                            }
                            .buttonStyle(.plain)
                            .padding(.trailing, 14)
                        }
                        .background(AppTheme.inputBackground)
                        .cornerRadius(14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(AppTheme.border, lineWidth: 1)
                        )
                        .animation(.easeInOut(duration: 0.15), value: draftQuery.isEmpty)

                        Button { submitSearch() } label: {
                            Image(systemName: "arrow.right")
                                .font(.body.weight(.semibold))
                                .foregroundColor(.white)
                                .frame(width: 54, height: 54)
                                .background(
                                    draftQuery.isEmpty
                                        ? AnyShapeStyle(AppTheme.accent.opacity(0.4))
                                        : AnyShapeStyle(AppTheme.accentGradient)
                                )
                                .cornerRadius(14)
                        }
                        .buttonStyle(.plain)
                        .disabled(draftQuery.isEmpty)
                        .animation(.easeInOut(duration: 0.15), value: draftQuery.isEmpty)
                    }

                    // Hint chips
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Try searching for")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary.opacity(0.6))
                            .padding(.leading, 4)

                        HintChipsView(chips: viewModel.hintChips) { chip in
                            draftQuery = chip
                            submitSearch()
                        }
                    }

                    // Parsed terms
                    if !viewModel.parsedTerms.isEmpty && !viewModel.results.isEmpty {
                        ParsedTermsView(terms: viewModel.parsedTerms)
                    }

                    // Results count
                    if viewModel.totalResults > 0 {
                        HStack {
                            Image(systemName: "list.bullet")
                                .font(.caption2)
                                .foregroundColor(AppTheme.textSecondary)
                            Text("\(viewModel.totalResults.formatted()) results found")
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary)
                            Spacer()
                        }
                    }

                    // Content
                    if viewModel.isLoading {
                        LoadingView(message: "Searching...")
                    } else if let error = viewModel.errorMessage {
                        VStack(spacing: 12) {
                            Image(systemName: "exclamationmark.triangle")
                                .font(.largeTitle)
                                .foregroundColor(AppTheme.accentRed)
                            Text(error)
                                .font(.subheadline)
                                .foregroundColor(AppTheme.accentRed)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.vertical, 40)
                    } else if viewModel.results.isEmpty && !viewModel.query.isEmpty && viewModel.totalResults == 0 {
                        VStack(spacing: 12) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 44))
                                .foregroundColor(AppTheme.textSecondary.opacity(0.3))
                            Text("No results found")
                                .font(.headline)
                                .foregroundColor(AppTheme.textSecondary)
                            Text("Try different keywords or check your spelling")
                                .font(.subheadline)
                                .foregroundColor(AppTheme.textSecondary.opacity(0.6))
                                .multilineTextAlignment(.center)
                        }
                        .padding(.vertical, 40)
                    } else if viewModel.results.isEmpty && viewModel.query.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "wineglass.fill")
                                .font(.system(size: 48))
                                .foregroundStyle(AppTheme.accentGradient)
                                .padding(.top, 4)
                            Text("Search by name, flavour, region, or price")
                                .font(.subheadline)
                                .foregroundColor(AppTheme.textSecondary.opacity(0.7))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                            Text("Or scan a bottle label with the camera icon")
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary.opacity(0.5))
                        }
                        .padding(.top, 8)
                        .padding(.bottom, 4)

                        // Featured whiskey card
                        if let featured = featuredVM.current {
                            FeaturedWhiskeyCard(featured: featured) { name in
                                draftQuery = name
                                submitSearch()
                            }
                        } else {
                            // Show placeholder immediately - don't block UI with spinner
                            FeaturedWhiskeyPlaceholder()
                        }
                    } else {
                        SearchResultsList(
                            results: viewModel.results,
                            favorites: favorites,
                            onToggleFavorite: { review in
                                guard let user = authManager.currentUser else { return }
                                Task { await favoritesVM.toggle(review, userUUID: user.id.uuidString) }
                            },
                            onEditNotes: { favoritesVM.editingNotes = $0 }
                        )
                    }

                    // Pagination
                    if viewModel.totalResults > viewModel.pageSize {
                        PaginationControls(
                            currentPage: viewModel.currentPage,
                            totalPages: viewModel.totalPages,
                            hasPrevious: viewModel.hasPreviousPage,
                            hasNext: viewModel.hasNextPage,
                            onPrevious: { Task { await viewModel.previousPage() } },
                            onNext: { Task { await viewModel.nextPage() } }
                        )
                    }
                }
                .padding()
            }
            .scrollDismissesKeyboard(.immediately)
        }
        .task { await viewModel.loadReviewCount() }
        .task(priority: .low) {
            // Load featured whiskey with low priority - don't block the main UI
            await featuredVM.loadCurrent()
        }
        .task {
            // Pre-load camera after a brief delay to avoid slowing down initial view load
            try? await Task.sleep(for: .milliseconds(500))
            // Only preload if camera permission is already granted
            if AVCaptureDevice.authorizationStatus(for: .video) == .authorized {
                shouldPreloadCamera = true
            }
        }
        .background(
            Group {
                if shouldPreloadCamera && !showScanner {
                    CameraPreloader()
                        .frame(width: 0, height: 0)
                        .opacity(0)
                }
            }
        )
        .fullScreenCover(isPresented: $showScanner) {
            BottleScannerView { query in
                draftQuery = query
                viewModel.query = query
                Task { await viewModel.search() }
            }
        }
        .navigationDestination(for: ScotchReview.self) { review in
            ScotchDetailView(scotchName: review.name)
        }
    }

    private func submitSearch() {
        viewModel.query = draftQuery
        Task { await viewModel.search() }
    }
}
