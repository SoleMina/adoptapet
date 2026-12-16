import Foundation


// POST /api/auth/firebase
struct AuthRespuesta: Codable {
    let token: String
    let tokenType: String
    let expiresIn: Int
    let user: UsuarioAPI
}

// GET y PUT /api/users/me
struct UsuarioAPI: Codable {
    let id: Int64
    let username: String
    let email: String
    let role: String
    let firstName: String?
    let lastName: String?
    let documentType: String?
    let dni: String?
    let birthDate: String?
    let phone: String?
    let address: String?
}

// GET /api/pets y /api/pets/{id}
struct MascotaAPI: Codable {
    let id: Int64
    let name: String
    let species: String
    let breed: String?
    let sex: String
    let ageYears: Int?
    let ageMonths: Int?
    let healthStatus: String
    let adoptionStatus: String
    let observations: String?
    let imageUrl: String?
    let createdAt: String?
}

struct SolicitudAPI: Codable {
    let id: Int64
    let petId: Int64
    let petName: String
    let petSpecies: String?
    let status: String
    let adoptionReason: String?
    let housingType: String?
    let otherPets: String?
    let householdSize: Int?
    let rejectionReason: String?
    let cancellationReason: String?
    let createdAt: String?
}

// Cuerpo de PUT /api/users/me
struct PerfilPeticion: Codable {
    let email: String
    let firstName: String
    let lastName: String
    let documentType: String
    let dni: String
    let birthDate: String
    let phone: String
    let address: String?
}

struct ErrorAPI: Codable {
    let detail: String?
    let errors: [String: String]?
}
