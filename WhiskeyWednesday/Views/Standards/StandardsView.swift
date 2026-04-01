import SwiftUI

// MARK: - Source metadata

struct WhiskeyStandardSource {
    let sourceId: String
    let organizationName: String   // Full name, e.g. "Scotch Whisky Association"
    let shortName: String          // Abbreviation, e.g. "SWA"
    let regulationName: String     // Name of the legal standard
    let flag: String
    let color: Color
    let description: String
    let legalFramework: String

    static let all: [WhiskeyStandardSource] = [
        WhiskeyStandardSource(
            sourceId: "SWA",
            organizationName: "Scotch Whisky Association",
            shortName: "SWA",
            regulationName: "Scotch Whisky Regulations 2009",
            flag: "🏴󠁧󠁢󠁳󠁣󠁴󠁿",
            color: AppTheme.categoryScotch,
            description: "5 legal categories defining Scotch Whisky",
            legalFramework: "SI 2009/2890 · Scotland"
        ),
        WhiskeyStandardSource(
            sourceId: "Irish_Technical_File",
            organizationName: "Dept. of Agriculture, Food & Marine",
            shortName: "DAFM",
            regulationName: "Irish Whiskey Technical File",
            flag: "🇮🇪",
            color: AppTheme.categoryIrish,
            description: "4 categories defining Irish Whiskey",
            legalFramework: "DAFM 2022 · Ireland"
        ),
        WhiskeyStandardSource(
            sourceId: "JSLMA",
            organizationName: "Japan Spirits & Liqueurs Makers Association",
            shortName: "JSLMA",
            regulationName: "Japanese Whisky Standard 2021",
            flag: "🇯🇵",
            color: AppTheme.categoryJapanese,
            description: "5 categories defining Japanese Whisky",
            legalFramework: "JSLMA 2021 · Japan"
        ),
        WhiskeyStandardSource(
            sourceId: "TTB",
            organizationName: "Alcohol & Tobacco Tax & Trade Bureau",
            shortName: "TTB",
            regulationName: "Standards of Identity for Distilled Spirits",
            flag: "🇺🇸",
            color: AppTheme.categoryBourbon,
            description: "9 categories defining American Whiskey",
            legalFramework: "27 CFR §5.143 · United States"
        )
    ]
}

// MARK: - Main standards view

struct StandardsView: View {
    @StateObject private var viewModel = StandardsViewModel()

    private let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            if viewModel.isLoading {
                LoadingView(message: "Loading standards...")
            } else if let error = viewModel.errorMessage {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundColor(AppTheme.accentRed)
                    Text(error)
                        .font(.subheadline)
                        .foregroundColor(AppTheme.accentRed)
                        .multilineTextAlignment(.center)
                    Button("Retry") {
                        Task { await viewModel.loadStandards() }
                    }
                    .foregroundColor(AppTheme.accent)
                }
                .padding()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Page header
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Whiskey Standards")
                                .font(.title2.bold())
                                .foregroundColor(AppTheme.textPrimary)
                            Text("Official regulatory standards from the world's leading whisky authorities.")
                                .font(.subheadline)
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        .padding(.horizontal)

                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(WhiskeyStandardSource.all, id: \.sourceId) { source in
                                NavigationLink {
                                    StandardsCategoryListView(
                                        source: source,
                                        standards: viewModel.standards(for: source.sourceId)
                                    )
                                } label: {
                                    SourceCard(
                                        source: source,
                                        count: viewModel.standards(for: source.sourceId).count
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.vertical)
                }
            }
        }
        .navigationTitle("Standards")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.loadStandards()
        }
    }
}

// MARK: - Source card tile

private struct SourceCard: View {
    let source: WhiskeyStandardSource
    let count: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Flag + category count
            HStack(alignment: .top) {
                Text(source.flag)
                    .font(.system(size: 34))
                Spacer()
                Text("\(count)")
                    .font(.title2.bold())
                    .foregroundColor(source.color)
            }

            // Full organization name
            Text(source.organizationName)
                .font(.caption.bold())
                .foregroundColor(AppTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .lineLimit(2)

            // Abbreviation badge
            Text(source.shortName)
                .font(.caption2.bold())
                .foregroundColor(source.color)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(source.color.opacity(0.18))
                .cornerRadius(6)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(source.color.opacity(0.4), lineWidth: 1)
                )

            // Regulation name
            Text(source.regulationName)
                .font(.caption2)
                .foregroundColor(AppTheme.textSecondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            // Legal citation
            Text(source.legalFramework)
                .font(.caption2)
                .foregroundColor(source.color.opacity(0.8))
                .lineLimit(1)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(source.color.opacity(0.45), lineWidth: 1.5)
        )
    }
}

// MARK: - Category list for one source

struct StandardsCategoryListView: View {
    let source: WhiskeyStandardSource
    let standards: [WhiskeyStandard]

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            if standards.isEmpty {
                LoadingView(message: "Loading categories...")
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
                        // Full name + abbreviation header
                        VStack(alignment: .leading, spacing: 4) {
                            Text(source.organizationName)
                                .font(.subheadline.bold())
                                .foregroundColor(AppTheme.textPrimary)
                            Text("\(source.shortName) · \(source.regulationName)")
                                .font(.caption)
                                .foregroundColor(source.color)
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 8)

                        ForEach(standards) { standard in
                            NavigationLink {
                                StandardReviewsView(standard: standard, accentColor: source.color)
                            } label: {
                                StandardCategoryCard(standard: standard, accentColor: source.color)
                            }
                            .buttonStyle(.plain)
                            .padding(.horizontal)
                        }
                        .padding(.bottom)
                    }
                    .padding(.top)
                }
            }
        }
        .navigationTitle("\(source.shortName) Categories")
        .navigationBarTitleDisplayMode(.inline)
    }
}
