import Foundation

// Modelos Codable que representan el JSON del backend AdoptaPet (Spring Boot en Oracle Cloud).
// Separan "datos que llegan del API" de las entidades de Core Data, que funcionan como caché local.
// Las fechas llegan como texto ("2026-11-24T00:38:46.634893" o "1995-05-15") y se convierten con APIService.fecha(_:).

// POST /api/auth/login y POST /api/auth/firebase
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
    /// DNI, CE o PASSPORT (las cuentas anteriores llegan como DNI)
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

// GET /api/applications/me, POST /api/applications y PUT /api/applications/{id}/withdraw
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

// Cuerpo de PUT /api/users/me (el backend exige documento, fecha de nacimiento y teléfono)
struct PerfilPeticion: Codable {
    let email: String
    let firstName: String
    let lastName: String
    /// DNI, CE o PASSPORT: se envía siempre para no perder el tipo guardado
    let documentType: String
    let dni: String
    let birthDate: String
    let phone: String
    let address: String?
}

// Error estándar de Spring (ProblemDetail): {"detail": "...", "errors": {"campo": "mensaje"}}
struct ErrorAPI: Codable {
    let detail: String?
    let errors: [String: String]?
}
