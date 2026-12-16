import Foundation

final class MascotasAPIService {

    static let shared = MascotasAPIService()

    private init() {}

    func listarDisponibles(completion: @escaping (Result<[MascotaAPI], Error>) -> Void) {
        APIService.shared.enviar([MascotaAPI].self, ruta: "/api/pets?status=AVAILABLE", autenticado: false, completion: completion)
    }

    func obtener(id: Int64, completion: @escaping (Result<MascotaAPI, Error>) -> Void) {
        APIService.shared.enviar(MascotaAPI.self, ruta: "/api/pets/\(id)", autenticado: false, completion: completion)
    }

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
