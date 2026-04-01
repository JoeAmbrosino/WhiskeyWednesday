import Foundation

struct WhiskeyStandard: Identifiable, Decodable {
    let standardId: String
    let source: String
    let categoryName: String
    let country: String?
    let definition: String?
    let giStatus: String?
    let notes: String?
    let sourceUrl: String?
    let agingRequirements: AgingRequirements?
    let distillationRequirements: DistillationRequirements?
    let grainRequirements: GrainRequirements?
    let geographicRestrictions: GeographicRestrictions?

    var id: String { standardId }

    struct AgingRequirements: Decodable {
        let minimumYears: Double?
        let minimumYearsForStraight: Double?
        let maximumCaskVolumeLitres: Int?
        let caskType: String?
        let location: String?
        let notes: String?

        enum CodingKeys: String, CodingKey {
            case minimumYears = "minimum_years"
            case minimumYearsForStraight = "minimum_years_for_straight"
            case maximumCaskVolumeLitres = "maximum_cask_volume_litres"
            case caskType = "cask_type"
            case location
            case notes
        }
    }

    struct DistillationRequirements: Decodable {
        let stillType: String?
        let maximumAbv: Double?
        let maximumProof: Double?
        let notes: String?

        enum CodingKeys: String, CodingKey {
            case stillType = "still_type"
            case maximumAbv = "maximum_abv"
            case maximumProof = "maximum_proof"
            case notes
        }
    }

    struct GrainRequirements: Decodable {
        let primaryGrain: String?
        let minimumPrimaryGrainPct: Double?
        let notes: String?

        enum CodingKeys: String, CodingKey {
            case primaryGrain = "primary_grain"
            case minimumPrimaryGrainPct = "minimum_primary_grain_pct"
            case notes
        }
    }

    struct GeographicRestrictions: Decodable {
        let country: String?
        let region: String?
        let singleDistillery: Bool?
        let notes: String?

        enum CodingKeys: String, CodingKey {
            case country
            case region
            case singleDistillery = "single_distillery"
            case notes
        }
    }

    enum CodingKeys: String, CodingKey {
        case standardId = "standard_id"
        case source
        case categoryName = "category_name"
        case country
        case definition
        case giStatus = "gi_status"
        case notes
        case sourceUrl = "source_url"
        case agingRequirements = "aging_requirements"
        case distillationRequirements = "distillation_requirements"
        case grainRequirements = "grain_requirements"
        case geographicRestrictions = "geographic_restrictions"
    }
}
