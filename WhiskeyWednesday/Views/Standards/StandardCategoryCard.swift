import SwiftUI

struct StandardCategoryCard: View {
    let standard: WhiskeyStandard
    let accentColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {

            // Header row
            HStack(alignment: .top, spacing: 8) {
                Text(standard.categoryName)
                    .font(.headline.bold())
                    .foregroundColor(accentColor)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                if let gi = standard.giStatus {
                    Text(gi.contains("Protected") ? "GI" : "STD")
                        .font(.caption2.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(gi.contains("Protected") ? accentColor : AppTheme.textSecondary)
                        .cornerRadius(4)
                }
            }

            // Definition
            if let definition = standard.definition {
                Text(definition)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
                    .lineLimit(3)
            }

            Divider()
                .background(AppTheme.border)

            // Stats grid — 2 columns
            let stats = buildStats()
            if !stats.isEmpty {
                LazyVGrid(
                    columns: [GridItem(.flexible()), GridItem(.flexible())],
                    alignment: .leading,
                    spacing: 8
                ) {
                    ForEach(stats, id: \.label) { stat in
                        StatChip(icon: stat.icon, label: stat.label, value: stat.value, color: accentColor)
                    }
                }
            }

            // Browse reviews footer
            HStack {
                Text("Browse reviews")
                    .font(.caption)
                    .foregroundColor(accentColor.opacity(0.8))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundColor(accentColor.opacity(0.5))
            }
            .padding(.top, 2)
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(accentColor.opacity(0.3), lineWidth: 1)
        )
    }

    // MARK: - Stats builder

    private struct Stat {
        let icon: String
        let label: String
        let value: String
    }

    private func buildStats() -> [Stat] {
        var stats: [Stat] = []

        if let grain = grainLabel {
            stats.append(Stat(icon: "🌾", label: "Grain", value: grain))
        }
        if let age = ageLabel {
            stats.append(Stat(icon: "⏱️", label: "Min Age", value: age))
        }
        if let proof = proofLabel {
            stats.append(Stat(icon: "🔥", label: "Max Distillation", value: proof))
        }
        if let cask = caskLabel {
            stats.append(Stat(icon: "🪵", label: "Cask", value: cask))
        }
        if let origin = originLabel {
            stats.append(Stat(icon: "📍", label: "Origin", value: origin))
        }
        if let still = stillLabel {
            stats.append(Stat(icon: "🏭", label: "Still", value: still))
        }
        return stats
    }

    // MARK: - Computed labels

    private var grainLabel: String? {
        guard let req = standard.grainRequirements else { return nil }
        if let grain = req.primaryGrain {
            if let pct = req.minimumPrimaryGrainPct {
                return "≥\(Int(pct))% \(grain.capitalized)"
            }
            return grain.capitalized
        }
        if let notes = req.notes {
            return String(notes.prefix(28)) + (notes.count > 28 ? "…" : "")
        }
        return nil
    }

    private var ageLabel: String? {
        guard let req = standard.agingRequirements else { return nil }
        if let years = req.minimumYears {
            return "\(formatYears(years)) minimum"
        }
        if let years = req.minimumYearsForStraight {
            return "\(formatYears(years)) (Straight)"
        }
        return "None required"
    }

    private var proofLabel: String? {
        guard let req = standard.distillationRequirements else { return nil }
        if let abv = req.maximumAbv {
            return "< \(String(format: "%.1f", abv * 100))% ABV"
        }
        if let proof = req.maximumProof {
            return "< \(Int(proof)) proof"
        }
        return nil
    }

    private var caskLabel: String? {
        guard let req = standard.agingRequirements else { return nil }
        let volSuffix = req.maximumCaskVolumeLitres.map { " ≤\($0)L" } ?? ""
        if let cask = req.caskType {
            if cask.contains("charred new oak") { return "New Charred Oak\(volSuffix)" }
            if cask.contains("used or uncharred") { return "Used/Uncharred Oak\(volSuffix)" }
            if cask.contains("oak or other wooden") { return "Oak/Wooden\(volSuffix)" }
            if cask.contains("wooden") { return "Wooden Casks\(volSuffix)" }
            if cask.contains("oak") { return "Oak\(volSuffix)" }
            return String(cask.prefix(22)) + "…\(volSuffix)"
        }
        if let vol = req.maximumCaskVolumeLitres { return "Max \(vol)L" }
        return nil
    }

    private var originLabel: String? {
        if let geo = standard.geographicRestrictions {
            var parts: [String] = []
            if let region = geo.region { parts.append(region) }
            if let country = geo.country { parts.append(country) }
            if let single = geo.singleDistillery, single { parts.append("Single Distillery") }
            if !parts.isEmpty { return parts.joined(separator: ", ") }
        }
        return standard.country
    }

    private var stillLabel: String? {
        guard let still = standard.distillationRequirements?.stillType else { return nil }
        if still.lowercased().contains("any") { return nil }
        return still.capitalized
    }

    private func formatYears(_ years: Double) -> String {
        years == Double(Int(years)) ? "\(Int(years)) yr" : "\(years) yr"
    }
}

// MARK: - Stat chip subview

private struct StatChip: View {
    let icon: String
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 3) {
                Text(icon).font(.caption)
                Text(label)
                    .font(.caption2)
                    .foregroundColor(AppTheme.textSecondary)
            }
            Text(value)
                .font(.caption.bold())
                .foregroundColor(AppTheme.textPrimary)
                .lineLimit(2)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.1))
        .cornerRadius(8)
    }
}
