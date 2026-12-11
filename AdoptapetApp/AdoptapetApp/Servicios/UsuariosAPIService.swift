import Foundation

/// Cuenta y perfil del adoptante en user-service (/api/auth y /api/users/me).
final class UsuariosAPIService {

    static let shared = UsuariosAPIService()

    private init() {}

    private struct LoginPeticion: Encodable {
        let username: String
        let password: String
    }

    private struct FirebasePeticion: Encodable {
        let idToken: String
        let username: String?
        let firstName: String?
        let lastName: String?
    }

    /// Modo práctica (sin Firebase): usuario y contraseña del backend -> JWT.
    func iniciarSesion(usuario: String, contrasena: String, completion: @escaping (Result<AuthRespuesta, Error>) -> Void) {
        APIService.shared.enviarJSON(AuthRespuesta.self, metodo: "POST", ruta: "/api/auth/login",
                                     cuerpo: LoginPeticion(username: usuario, password: contrasena),
                                     autenticado: false, completion: completion)
    }

    /// Con Firebase: canjea el ID token por el JWT del backend (la primera vez crea el adoptante).
    func iniciarSesionFirebase(idToken: String, usuario: String?, nombres: String?, apellidos: String?,
                               completion: @escaping (Result<AuthRespuesta, Error>) -> Void) {
        let cuerpo = FirebasePeticion(idToken: idToken, username: usuario, firstName: nombres, lastName: apellidos)
        APIService.shared.enviarJSON(AuthRespuesta.self, metodo: "POST", ruta: "/api/auth/firebase",
                                     cuerpo: cuerpo, autenticado: false, completion: completion)
    }

    func obtenerPerfil(completion: @escaping (Result<UsuarioAPI, Error>) -> Void) {
        APIService.shared.enviar(UsuarioAPI.self, ruta: "/api/users/me", completion: completion)
    }

    func actualizarPerfil(_ perfil: PerfilPeticion, completion: @escaping (Result<UsuarioAPI, Error>) -> Void) {
        APIService.shared.enviarJSON(UsuarioAPI.self, metodo: "PUT", ruta: "/api/users/me", cuerpo: perfil, completion: completion)
    }
}
