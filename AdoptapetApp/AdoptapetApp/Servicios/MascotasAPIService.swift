import Foundation

/// Catálogo de mascotas de pet-service (/api/pets). Es público: no necesita sesión.
final class MascotasAPIService {

    static let shared = MascotasAPIService()

    private init() {}

    /// Mascotas disponibles para adopción.
    func listarDisponibles(completion: @escaping (Result<[MascotaAPI], Error>) -> Void) {
        APIService.shared.enviar([MascotaAPI].self, ruta: "/api/pets?status=AVAILABLE", autenticado: false, completion: completion)
    }

    /// Una mascota (por ejemplo, la de una solicitud que ya no aparece en el catálogo).
    func obtener(id: Int64, completion: @escaping (Result<MascotaAPI, Error>) -> Void) {
        APIService.shared.enviar(MascotaAPI.self, ruta: "/api/pets/\(id)", autenticado: false, completion: completion)
    }

    /// Descarga en segundo plano las fotos que faltan y avisa cuando termina cada una.
    func descargarFotos(de mascotas: [MascotaEntity], alTerminarCada: @escaping (MascotaEntity) -> Void) {
        for mascota in mascotas where mascota.fotoData == nil {
            guard let ruta = mascota.imagenURL else { continue }
            APIService.shared.descargarImagen(ruta: ruta) { datos in
                guard let datos, mascota.imagenURL == ruta else { return }
                mascota.fotoData = datos
                Sesion.guardarContexto()
                alTerminarCada(mascota)
            }
        }
    }
}
