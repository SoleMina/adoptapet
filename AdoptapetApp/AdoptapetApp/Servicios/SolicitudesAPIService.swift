import UIKit

/// Solicitudes de adopción del adoptante en adoption-service (/api/applications).
final class SolicitudesAPIService {

    static let shared = SolicitudesAPIService()

    private init() {}

    private struct MotivoPeticion: Encodable {
        let reason: String
    }

    func misSolicitudes(completion: @escaping (Result<[SolicitudAPI], Error>) -> Void) {
        APIService.shared.enviar([SolicitudAPI].self, ruta: "/api/applications/me", completion: completion)
    }

    /// Trae las solicitudes del backend y actualiza Core Data (caché que leen Mis solicitudes y Avisos).
    /// Las mascotas que ya no están en el catálogo se completan con GET /api/pets/{id}.
    func sincronizar(usuario: UsuarioEntity, completion: @escaping (Error?) -> Void) {
        misSolicitudes { resultado in
            switch resultado {
            case .success(let lista):
                let incompletas = SolicitudEntity.sincronizar(lista, usuario: usuario)
                for mascota in incompletas {
                    MascotasAPIService.shared.obtener(id: mascota.idRemoto) { resultado in
                        guard case .success(let api) = resultado else { return }
                        mascota.actualizar(desde: api)
                        Sesion.guardarContexto()
                        MascotasAPIService.shared.descargarFotos(de: [mascota]) { _ in }
                    }
                }
                completion(nil)
            case .failure(let error):
                completion(error)
            }
        }
    }

    /// Envía la solicitud como multipart/form-data: datos del hogar y motivo + DNI y comprobante de domicilio.
    /// Los datos personales (paso 1) se guardan antes en el perfil con PUT /api/users/me.
    func enviar(_ borrador: SolicitudBorrador, completion: @escaping (Result<SolicitudAPI, Error>) -> Void) {
        guard let dni = archivo(campo: "dniFile", datos: borrador.documentoDNI, nombre: borrador.documentoDNINombre, base: "dni"),
              let domicilio = archivo(campo: "addressProofFile", datos: borrador.documentoDomicilio,
                                      nombre: borrador.documentoDomicilioNombre, base: "domicilio") else {
            completion(.failure(APIError.servidor(codigo: 400, mensaje: "Adjunta tu DNI y tu comprobante de domicilio (PDF, JPG o PNG).")))
            return
        }
        let campos = [
            "petId": "\(borrador.mascota.idRemoto)",
            "adoptionReason": borrador.motivo,
            "housingType": borrador.tipoVivienda,
            "householdSize": "\(borrador.personasHogar)",
            "otherPets": borrador.otrasMascotas ? "Sí" : "No",
            // El backend pide experiencia con mascotas; la app solo pregunta si tiene otras en casa
            "petExperience": borrador.otrasMascotas ? "Tiene otras mascotas en casa" : "No tiene otras mascotas en casa",
            "comments": "Enviada desde la app iOS"
        ]
        let multipart = APIService.shared.cuerpoMultipart(campos: campos, archivos: [dni, domicilio])
        APIService.shared.enviar(SolicitudAPI.self, metodo: "POST", ruta: "/api/applications", cuerpo: multipart.datos,
                                 contentType: multipart.contentType, completion: completion)
    }

    /// El adoptante cancela su solicitud pendiente indicando el motivo.
    func cancelar(idRemoto: Int64, motivo: String, completion: @escaping (Result<SolicitudAPI, Error>) -> Void) {
        APIService.shared.enviarJSON(SolicitudAPI.self, metodo: "PUT", ruta: "/api/applications/\(idRemoto)/withdraw",
                                     cuerpo: MotivoPeticion(reason: motivo), completion: completion)
    }

    /// El backend acepta PDF, JPG o PNG. Otras imágenes (por ejemplo HEIC de la galería) se convierten a JPG.
    private func archivo(campo: String, datos: Data?, nombre: String?, base: String) -> APIService.Archivo? {
        guard let datos else { return nil }
        let extension_ = (nombre as NSString?)?.pathExtension.lowercased() ?? ""
        switch extension_ {
        case "pdf":
            return APIService.Archivo(campo: campo, nombre: "\(base).pdf", tipo: "application/pdf", datos: datos)
        case "png":
            return APIService.Archivo(campo: campo, nombre: "\(base).png", tipo: "image/png", datos: datos)
        case "jpg", "jpeg":
            return APIService.Archivo(campo: campo, nombre: "\(base).jpg", tipo: "image/jpeg", datos: datos)
        default:
            guard let jpg = UIImage(data: datos)?.jpegData(compressionQuality: 0.85) else { return nil }
            return APIService.Archivo(campo: campo, nombre: "\(base).jpg", tipo: "image/jpeg", datos: jpg)
        }
    }
}
