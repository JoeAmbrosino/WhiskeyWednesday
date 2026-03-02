import SwiftUI

struct BrowseView: View {
    @StateObject private var viewModel = BrowseViewModel()

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            Group {
                if viewModel.isLoading {
                    LoadingView(message: "Loading scotches...")
                } else if let error = viewModel.errorMessage {
                    VStack(spacing: 12) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                            .foregroundColor(AppTheme.accentRed)
                        Text(error)
                            .font(.subheadline)
                            .foregroundColor(AppTheme.accentRed)

                        Button("Retry") {
                            Task { await viewModel.loadNames() }
                        }
                        .foregroundColor(AppTheme.accent)
                        .padding(.top, 8)
                    }
                } else {
                    List {
                        Section {
                            ForEach(viewModel.filteredNames, id: \.self) { name in
                                NavigationLink(value: name) {
                                    HStack {
                                        Image(systemName: "wineglass")
                                            .foregroundColor(AppTheme.accent)
                                            .frame(width: 24)
                                        Text(name)
                                            .foregroundColor(AppTheme.textPrimary)
                                    }
                                }
                                .listRowBackground(AppTheme.cardBackground)
                            }
                        } header: {
                            Text("\(viewModel.filteredNames.count) scotches")
                                .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .searchable(text: $viewModel.filterText, prompt: "Filter by name...")
                    .refreshable {
                        await viewModel.loadNames()
                    }
                }
            }
        }
        .navigationTitle("Browse")
        .navigationBarTitleDisplayMode(.large)
        .navigationDestination(for: String.self) { name in
            ScotchDetailView(scotchName: name)
        }
        .task {
            if viewModel.names.isEmpty {
                await viewModel.loadNames()
            }
        }
    }
}
