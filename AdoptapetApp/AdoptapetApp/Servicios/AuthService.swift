import Foundation

#if canImport(FirebaseAuth)
import FirebaseAuth
import FirebaseCore
#endif

/// Firebase Auth para el registro y el ingreso de adoptantes (misma estructura que ClimaFavoritos).
/// Firebase guarda la contraseña; luego su ID token se canjea en el backend (POST /api/auth/firebase)
/// por el JWT de AdoptaPet, que es el que usan las demás peticiones al API.
final class AuthService {

    static let shared = AuthService()

    private init() {}

    // AUTH 1:
    // Firebase está listo solo si el SDK está instalado y existe GoogleService-Info.plist.
    // Si falta el plist, la app funciona en "modo práctica": ingresa con el usuario y la contraseña
    // del backend (POST /api/auth/login) y el registro se hace desde la web.
    var authDisponible: Bool {
        #if canImport(FirebaseAuth)
        return FirebaseApp.app() != nil
        #else
        return false
        #endif
    }

    // AUTH 2:
    // Firebase recuerda la sesión entre aperturas de la app.
    var usuarioYaInicioSesion: Bool {
        #if canImport(FirebaseAuth)
        return authDisponible && Auth.auth().currentUser != nil
        #else
        return false
        #endif
    }

    // AUTH 3: ingresar con correo y contraseña.
    func iniciarSesion(email: String, password: String, completion: @escaping (Result<Void, Error>) -> Void) {
        #if canImport(FirebaseAuth)
        Auth.auth().signIn(withEmail: email, password: password) { _, error in
            DispatchQueue.main.async {
                if let error {
                    completion(.failure(AuthService.traducir(error)))
                } else {
                    completion(.success(()))
                }
            }
        }
        #else
        completion(.failure(AuthError.noConfigurado))
        #endif
    }

    // AUTH 4: crear la cuenta. Al crearla, el usuario queda con sesión iniciada en Firebase.
    func registrar(email: String, password: String, completion: @escaping (Result<Void, Error>) -> Void) {
        #if canImport(FirebaseAuth)
        Auth.auth().createUser(withEmail: email, password: password) { _, error in
            DispatchQueue.main.async {
                if let error {
                    completion(.failure(AuthService.traducir(error)))
                } else {
                    completion(.success(()))
                }
            }
        }
        #else
        completion(.failure(AuthError.noConfigurado))
        #endif
    }

    // AUTH 5: canjea el ID token de Firebase por el JWT del backend.
    // nombres/apellidos/usuario solo se usan la primera vez, para crear el adoptante en el backend.
    func iniciarSesionBackend(usuario: String? = nil, nombres: String? = nil, apellidos: String? = nil,
                              completion: @escaping (Result<AuthRespuesta, Error>) -> Void) {
        #if canImport(FirebaseAuth)
        guard let usuarioFirebase = Auth.auth().currentUser else {
            completion(.failure(AuthError.sinSesion))
            return
        }
        usuarioFirebase.getIDToken { idToken, error in
            guard let idToken else {
                DispatchQueue.main.async { completion(.failure(error.map(AuthService.traducir) ?? AuthError.sinSesion)) }
                return
            }
            UsuariosAPIService.shared.iniciarSesionFirebase(idToken: idToken, usuario: usuario, nombres: nombres,
                                                            apellidos: apellidos, completion: completion)
        }
        #else
        completion(.failure(AuthError.noConfigurado))
        #endif
    }

    // AUTH 6: el JWT del backend dura 1 hora; con Firebase se renueva sin pedir la contraseña.
    func renovarTokenBackend(completion: @escaping (Result<Void, Error>) -> Void) {
        iniciarSesionBackend { resultado in
            switch resultado {
            case .success(let respuesta):
                APIService.shared.token = respuesta.token
                completion(.success(()))
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }

    // AUTH 7: correo para restablecer la contraseña.
    func enviarRecuperacion(email: String, completion: @escaping (Result<Void, Error>) -> Void) {
        #if canImport(FirebaseAuth)
        Auth.auth().sendPasswordReset(withEmail: email) { error in
            DispatchQueue.main.async {
                if let error {
                    completion(.failure(AuthService.traducir(error)))
                } else {
                    completion(.success(()))
                }
            }
        }
        #else
        completion(.failure(AuthError.noConfigurado))
        #endif
    }

    // AUTH 8: si el backend rechaza el registro (por ejemplo, usuario repetido) se borra la cuenta recién creada
    // en Firebase para que la persona pueda intentarlo de nuevo con el mismo correo.
    func eliminarUsuarioActual() {
        #if canImport(FirebaseAuth)
        guard authDisponible else { return }
        Auth.auth().currentUser?.delete { _ in }
        #endif
    }

    func cerrarSesion() {
        #if canImport(FirebaseAuth)
        guard authDisponible else { return }
        try? Auth.auth().signOut()
        #endif
    }

    // MARK: - Errores de Firebase en español

    #if canImport(FirebaseAuth)
    nonisolated private static func traducir(_ error: Error) -> Error {
        let nsError = error as NSError
        guard nsError.domain == AuthErrorDomain, let codigo = AuthErrorCode(rawValue: nsError.code) else { return error }
        switch codigo {
        case .emailAlreadyInUse: return AuthError.mensaje("Ese correo ya tiene una cuenta. Inicia sesión.")
        case .invalidEmail: return AuthError.mensaje("Ingresa un correo electrónico válido.")
        case .weakPassword: return AuthError.mensaje("La contraseña debe tener al menos 6 caracteres.")
        case .wrongPassword, .invalidCredential, .userNotFound:
            return AuthError.mensaje("El correo o la contraseña son incorrectos.")
        case .userDisabled: return AuthError.mensaje("Tu cuenta está desactivada.")
        case .tooManyRequests: return AuthError.mensaje("Demasiados intentos. Espera un momento y vuelve a intentarlo.")
        case .networkError: return AuthError.mensaje("No hay conexión a internet.")
        case .requiresRecentLogin, .userTokenExpired, .invalidUserToken:
            return AuthError.mensaje("Tu sesión venció. Vuelve a iniciar sesión.")
        case .missingEmail: return AuthError.mensaje("Ingresa tu correo electrónico.")
        default:
            // Cualquier otro error de Firebase llega en inglés: se muestra un mensaje general en español.
            return AuthError.mensaje("No se pudo completar la operación. Intenta nuevamente.")
        }
    }
    #endif
}

enum AuthError: LocalizedError {
    case noConfigurado
    case sinSesion
    case mensaje(String)

    var errorDescription: String? {
        switch self {
        case .noConfigurado:
            return "Firebase Auth no está configurado (falta GoogleService-Info.plist)."
        case .sinSesion:
            return "No hay una sesión de Firebase activa."
        case .mensaje(let texto):
            return texto
        }
    }
}
