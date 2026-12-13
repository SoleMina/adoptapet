import Foundation
import Security

/// Cliente base del backend AdoptaPet (API Gateway publicado en Oracle Cloud).
/// Mismo flujo que ClimaAPIService: URLSession -> JSON -> Codable -> completion en el hilo principal.
/// Los servicios de cada tema (usuarios, mascotas, solicitudes) usan este cliente.
final class APIService {

    static let shared = APIService()

    private init() {}

    // Dominio del backend publicado en Oracle Cloud (el mismo que usa la web en Angular).
    static let urlBase = "https://148-116-104-143.sslip.io"

    // MARK: - Token JWT del backend

    // El JWT que entrega /api/auth/login o /api/auth/firebase se guarda en el Llavero (Keychain),
    // no en UserDefaults, porque es una credencial.
    var token: String? {
        get { Llavero.leer() }
        set { newValue == nil ? Llavero.borrar() : Llavero.guardar(newValue!) }
    }

    // MARK: - Peticiones

    /// Envía una petición y convierte la respuesta JSON al tipo indicado.
    /// - autenticado: agrega "Authorization: Bearer <token>".
    /// - Si el token venció (401) y hay sesión de Firebase, lo renueva una vez y repite la petición.
    func enviar<T: Decodable>(_ tipo: T.Type, metodo: String = "GET", ruta: String, cuerpo: Data? = nil,
                              contentType: String = "application/json", autenticado: Bool = true,
                              reintentar: Bool = true, completion: @escaping (Result<T, Error>) -> Void) {
        guard let url = URL(string: APIService.urlBase + ruta) else {
            DispatchQueue.main.async { completion(.failure(APIError.urlInvalida)) }
            return
        }

        var peticion = URLRequest(url: url)
        peticion.httpMethod = metodo
        peticion.timeoutInterval = 30
        peticion.setValue("application/json", forHTTPHeaderField: "Accept")
        if let cuerpo {
            peticion.httpBody = cuerpo
            peticion.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }
        if autenticado, let token {
            peticion.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        // URLSession descarga en segundo plano; la respuesta se procesa en el hilo principal
        URLSession.shared.dataTask(with: peticion) { data, respuesta, error in
            let codigo = (respuesta as? HTTPURLResponse)?.statusCode ?? 0
            let mensajeError = error?.localizedDescription
            DispatchQueue.main.async {
                self.procesar(T.self, data: data, codigo: codigo, mensajeError: mensajeError, autenticado: autenticado,
                              reintentar: reintentar, repetir: {
                    self.enviar(T.self, metodo: metodo, ruta: ruta, cuerpo: cuerpo, contentType: contentType,
                                autenticado: autenticado, reintentar: false, completion: completion)
                }, completion: completion)
            }
        }.resume()
    }

    private func procesar<T: Decodable>(_ tipo: T.Type, data: Data?, codigo: Int, mensajeError: String?, autenticado: Bool,
                                        reintentar: Bool, repetir: @escaping () -> Void,
                                        completion: @escaping (Result<T, Error>) -> Void) {
        if let mensajeError {
            completion(.failure(APIError.sinConexion(mensajeError)))
            return
        }

        // Token vencido: con Firebase se pide un token nuevo sin volver a escribir la contraseña
        if codigo == 401, autenticado {
            if reintentar, AuthService.shared.usuarioYaInicioSesion {
                AuthService.shared.renovarTokenBackend { resultado in
                    switch resultado {
                    case .success: repetir()
                    case .failure: completion(.failure(APIError.sesionExpirada))
                    }
                }
            } else {
                completion(.failure(APIError.sesionExpirada))
            }
            return
        }

        guard (200..<300).contains(codigo) else {
            let detalle = data.flatMap { try? JSONDecoder().decode(ErrorAPI.self, from: $0) }
            completion(.failure(APIError.servidor(codigo: codigo, mensaje: APIError.traducir(detalle, codigo: codigo))))
            return
        }

        guard let data else {
            completion(.failure(APIError.respuestaVacia))
            return
        }

        do {
            completion(.success(try JSONDecoder().decode(T.self, from: data)))
        } catch {
            completion(.failure(error))
        }
    }

    /// Igual que enviar(...), pero convierte el cuerpo Encodable a JSON.
    func enviarJSON<T: Decodable, C: Encodable>(_ tipo: T.Type, metodo: String, ruta: String, cuerpo: C,
                                                 autenticado: Bool = true, completion: @escaping (Result<T, Error>) -> Void) {
        do {
            let datos = try JSONEncoder().encode(cuerpo)
            enviar(tipo, metodo: metodo, ruta: ruta, cuerpo: datos, autenticado: autenticado, completion: completion)
        } catch {
            DispatchQueue.main.async { completion(.failure(error)) }
        }
    }

    /// Descarga una imagen del backend (por ejemplo /api/pets/images/xxx.png). Devuelve nil si falla.
    func descargarImagen(ruta: String, completion: @escaping (Data?) -> Void) {
        guard let url = URL(string: ruta.hasPrefix("http") ? ruta : APIService.urlBase + ruta) else {
            completion(nil)
            return
        }
        URLSession.shared.dataTask(with: url) { data, respuesta, _ in
            let correcta = ((respuesta as? HTTPURLResponse)?.statusCode ?? 0) == 200
            DispatchQueue.main.async { completion(correcta ? data : nil) }
        }.resume()
    }

    // MARK: - multipart/form-data (envío de la solicitud con sus 2 documentos)

    struct Archivo {
        let campo: String
        let nombre: String
        let tipo: String
        let datos: Data
    }

    func cuerpoMultipart(campos: [String: String], archivos: [Archivo]) -> (datos: Data, contentType: String) {
        let limite = "AdoptaPet-\(UUID().uuidString)"
        var cuerpo = Data()
        for (campo, valor) in campos.sorted(by: { $0.key < $1.key }) {
            cuerpo.append("--\(limite)\r\nContent-Disposition: form-data; name=\"\(campo)\"\r\n\r\n\(valor)\r\n")
        }
        for archivo in archivos {
            cuerpo.append("--\(limite)\r\nContent-Disposition: form-data; name=\"\(archivo.campo)\"; filename=\"\(archivo.nombre)\"\r\n")
            cuerpo.append("Content-Type: \(archivo.tipo)\r\n\r\n")
            cuerpo.append(archivo.datos)
            cuerpo.append("\r\n")
        }
        cuerpo.append("--\(limite)--\r\n")
        return (cuerpo, "multipart/form-data; boundary=\(limite)")
    }

    // MARK: - Fechas

    /// "2026-11-24T00:38:46.634893", "2026-11-24T00:38:46" o "1995-05-15" -> Date
    static func fecha(_ texto: String?) -> Date? {
        guard let texto, !texto.isEmpty else { return nil }
        let formato = DateFormatter()
        formato.locale = Locale(identifier: "en_US_POSIX")
        formato.timeZone = TimeZone(identifier: "America/Lima")
        for patron in ["yyyy-MM-dd'T'HH:mm:ss.SSSSSS", "yyyy-MM-dd'T'HH:mm:ss.SSS", "yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd"] {
            formato.dateFormat = patron
            if let fecha = formato.date(from: texto) { return fecha }
        }
        return nil
    }

    /// Date -> "1995-05-15" (formato LocalDate del backend)
    static func textoFechaAPI(_ fecha: Date) -> String {
        let formato = DateFormatter()
        formato.locale = Locale(identifier: "en_US_POSIX")
        formato.timeZone = TimeZone(identifier: "America/Lima")
        formato.dateFormat = "yyyy-MM-dd"
        return formato.string(from: fecha)
    }
}

// MARK: - Errores

enum APIError: LocalizedError {
    case urlInvalida
    case respuestaVacia
    case sinConexion(String)
    case sesionExpirada
    case servidor(codigo: Int, mensaje: String)

    var errorDescription: String? {
        switch self {
        case .urlInvalida:
            return "No se pudo construir la URL."
        case .respuestaVacia:
            return "El servidor no devolvió datos."
        case .sinConexion:
            return "No pudimos conectarnos con AdoptaPet. Revisa tu conexión a internet."
        case .sesionExpirada:
            return "Tu sesión expiró. Vuelve a iniciar sesión."
        case .servidor(_, let mensaje):
            return mensaje
        }
    }

    // Mensajes del backend (en inglés) que el usuario puede ver, traducidos al español.
    private static let traducciones = [
        "Invalid credentials": "El usuario o la contraseña son incorrectos.",
        "Your account is disabled": "Tu cuenta está desactivada. Comunícate con el albergue.",
        "Username is already registered": "Ese nombre de usuario ya está en uso.",
        "Email is already registered": "Ese correo ya pertenece a otra cuenta.",
        "DNI is already registered": "Ese DNI ya pertenece a otra cuenta.",
        "The pet is not available for adoption": "Esta mascota ya no está disponible para adopción.",
        "The pet is not fit for adoption right now": "Esta mascota no puede adoptarse por ahora.",
        "You already have a pending application for this pet": "Ya tienes una solicitud pendiente para esta mascota.",
        "The pet already has an approved or completed adoption": "Esta mascota ya tiene una adopción aprobada.",
        "Only PDF, JPG or PNG files are allowed": "Los documentos deben ser PDF, JPG o PNG.",
        "Only pending applications can be withdrawn": "Solo puedes cancelar solicitudes pendientes.",
        "Staff accounts sign in on the web with their username": "Las cuentas del albergue ingresan desde la web.",
        "First and last name are required to create the account": "Faltan tus nombres y apellidos para crear la cuenta.",
        "Invalid Firebase token": "No pudimos validar tu sesión. Vuelve a iniciar sesión.",
        "Invalid or expired Firebase token": "Tu sesión venció. Vuelve a iniciar sesión.",
        "The Firebase account has no email": "Tu cuenta no tiene un correo registrado.",
        "The DNI and the proof of address are required": "Adjunta tu documento de identidad y tu comprobante de domicilio.",
        "Complete your profile before applying: birth date, identity document and phone are required":
            "Completa tu perfil antes de postular: fecha de nacimiento, documento de identidad y teléfono.",
        "You must be at least 18 years old to adopt": "Debes ser mayor de 18 años para adoptar.",
        "The document number does not match the document type": "El número de documento no coincide con el tipo elegido.",
        "The file content does not match its type": "El archivo está dañado o no es un PDF, JPG o PNG válido."
    ]

    // Campos que el backend marca como inválidos, explicados en español.
    private static let camposInvalidos = [
        "adult": "Debes ser mayor de 18 años.",
        "dniValid": "El número de documento no coincide con el tipo elegido.",
        "dni": "Revisa el número de documento.",
        "documentType": "Elige el tipo de documento.",
        "firstName": "Revisa tus nombres (máximo 100 caracteres).",
        "lastName": "Revisa tus apellidos (máximo 100 caracteres).",
        "email": "Revisa tu correo electrónico.",
        "phone": "El teléfono debe tener 9 dígitos.",
        "birthDate": "Revisa tu fecha de nacimiento.",
        "address": "La dirección puede tener hasta 250 caracteres.",
        "householdSize": "Indica entre 1 y 30 personas en tu hogar.",
        "adoptionReason": "Revisa el motivo de adopción (máximo 1000 caracteres).",
        "housingType": "Elige el tipo de vivienda.",
        "petExperience": "Revisa tu experiencia con mascotas.",
        "otherPets": "Indica si tienes otras mascotas.",
        "comments": "Los comentarios son demasiado largos.",
        "reason": "Revisa el motivo (máximo 500 caracteres).",
        "username": "Usa de 3 a 50 letras minúsculas, números, punto, guion o guion bajo."
    ]

    static func traducir(_ error: ErrorAPI?, codigo: Int) -> String {
        if let detalle = error?.detail, let texto = traducciones[detalle] {
            return texto
        }
        if detalleEmpieza(error, "This email already has an AdoptaPet account") {
            return "Ese correo ya tiene una cuenta en AdoptaPet. Ingresa con tu usuario o verifica tu correo."
        }
        if detalleEmpieza(error, "Firebase sign-in is not configured") {
            return "El servidor aún no tiene configurado el ingreso con Firebase."
        }
        if let campos = error?.errors, !campos.isEmpty {
            let mensajes = campos.keys.sorted().map { camposInvalidos[$0] ?? "Hay un dato que no es válido." }
            return Array(NSOrderedSet(array: mensajes)).compactMap { $0 as? String }.joined(separator: "\n")
        }
        switch codigo {
        case 400: return "Revisa los datos ingresados e intenta nuevamente."
        case 401: return "No pudimos validar tu sesión. Vuelve a iniciar sesión."
        case 403: return "No tienes permiso para realizar esta acción."
        case 404: return "No encontramos lo que buscabas."
        case 409: return "No se pudo completar la acción porque los datos cambiaron. Actualiza e intenta de nuevo."
        case 413: return "Los archivos son demasiado grandes."
        case 500...599: return "El servidor de AdoptaPet no está disponible. Intenta más tarde."
        default: return "Ocurrió un error (código \(codigo)). Intenta nuevamente."
        }
    }

    private static func detalleEmpieza(_ error: ErrorAPI?, _ prefijo: String) -> Bool {
        error?.detail?.hasPrefix(prefijo) ?? false
    }
}

// MARK: - Ayudantes

private extension Data {
    mutating func append(_ texto: String) {
        append(Data(texto.utf8))
    }
}

/// Guarda el JWT del backend en el Llavero de iOS.
private enum Llavero {
    private static let consulta: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "com.cibertec.AdoptapetApp",
        kSecAttrAccount as String: "tokenBackend"
    ]

    static func guardar(_ valor: String) {
        borrar()
        var nueva = consulta
        nueva[kSecValueData as String] = Data(valor.utf8)
        nueva[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(nueva as CFDictionary, nil)
    }

    static func leer() -> String? {
        var busqueda = consulta
        busqueda[kSecReturnData as String] = true
        busqueda[kSecMatchLimit as String] = kSecMatchLimitOne
        var resultado: AnyObject?
        guard SecItemCopyMatching(busqueda as CFDictionary, &resultado) == errSecSuccess,
              let datos = resultado as? Data else { return nil }
        return String(data: datos, encoding: .utf8)
    }

    static func borrar() {
        SecItemDelete(consulta as CFDictionary)
    }
}
