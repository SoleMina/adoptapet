import UIKit

// Reglas de los datos personales, iguales a las del backend (user-service, PersonRules):
// mayor de 18 años (hora de Lima) y número de documento según su tipo.

/// Documento de identidad: DNI para peruanos, carné de extranjería o pasaporte para extranjeros.
/// `rawValue` es el código que usa el API.
enum DocumentoIdentidad: String, CaseIterable {
    case dni = "DNI"
    case ce = "CE"
    case pasaporte = "PASSPORT"

    /// Tipo guardado o recibido; sin tipo es DNI (cuentas anteriores).
    static func desde(_ codigo: String?) -> DocumentoIdentidad {
        DocumentoIdentidad(rawValue: codigo ?? "") ?? .dni
    }

    /// Orden de los segmentos en pantalla (DNI, CE, Pasaporte).
    var indice: Int { DocumentoIdentidad.allCases.firstIndex(of: self) ?? 0 }

    var nombre: String {
        switch self {
        case .dni: return "DNI"
        case .ce: return "Carné de extranjería"
        case .pasaporte: return "Pasaporte"
        }
    }

    private var patron: String {
        switch self {
        case .dni: return "^[0-9]{8}$"
        case .ce: return "^[0-9]{9,12}$"
        case .pasaporte: return "^[A-Z0-9]{6,12}$"
        }
    }

    var mensaje: String {
        switch self {
        case .dni: return "El DNI debe tener 8 dígitos."
        case .ce: return "El carné de extranjería debe tener de 9 a 12 dígitos."
        case .pasaporte: return "El pasaporte debe tener de 6 a 12 letras o números."
        }
    }

    var longitudMaxima: Int { self == .dni ? 8 : 12 }

    /// Sin espacios y en mayúsculas (los pasaportes pueden tener letras).
    static func normalizar(_ numero: String) -> String {
        numero.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    }

    func esValido(_ numero: String) -> Bool {
        ValidacionDatos.coincide(DocumentoIdentidad.normalizar(numero), patron)
    }

    /// Teclado numérico para DNI y CE; alfanumérico en mayúsculas para pasaporte.
    func configurar(_ campo: UITextField) {
        campo.keyboardType = self == .pasaporte ? .asciiCapable : .numberPad
        campo.autocapitalizationType = self == .pasaporte ? .allCharacters : .none
        campo.autocorrectionType = .no
        if campo.isFirstResponder { campo.reloadInputViews() }
    }
}

enum ValidacionDatos {

    static let edadMinima = 18
    static let edadMaxima = 120
    static let maxNombre = 100
    static let maxDireccion = 250

    /// Calendario gregoriano en hora de Lima: la edad se cuenta igual que en el backend.
    static let calendarioLima: Calendar = {
        var calendario = Calendar(identifier: .gregorian)
        calendario.timeZone = TimeZone(identifier: "America/Lima") ?? .current
        return calendario
    }()

    static func coincide(_ texto: String, _ patron: String) -> Bool {
        texto.range(of: patron, options: .regularExpression) != nil
    }

    /// Exactamente 9 dígitos ASCII (no acepta "²" ni dígitos de otros alfabetos).
    static func telefonoValido(_ telefono: String) -> Bool {
        coincide(telefono, "^[0-9]{9}$")
    }

    /// Fecha más reciente permitida: hoy menos 18 años.
    static var fechaMaximaNacimiento: Date {
        calendarioLima.date(byAdding: .year, value: -edadMinima, to: Date()) ?? Date()
    }

    static var fechaMinimaNacimiento: Date {
        calendarioLima.date(byAdding: .year, value: -edadMaxima, to: Date()) ?? Date()
    }

    static func esMayorDeEdad(_ fecha: Date) -> Bool {
        let hoy = calendarioLima.startOfDay(for: Date())
        let nacimiento = calendarioLima.startOfDay(for: fecha)
        let edad = calendarioLima.dateComponents([.year], from: nacimiento, to: hoy).year ?? 0
        return edad >= edadMinima
    }

    /// Selector de fecha de nacimiento: solo mayores de 18 y menores de 120 años, en hora de Lima.
    static func configurar(_ selector: UIDatePicker) {
        selector.datePickerMode = .date
        selector.preferredDatePickerStyle = .wheels
        selector.locale = Locale(identifier: "es_PE")
        selector.calendar = calendarioLima
        selector.timeZone = calendarioLima.timeZone
        selector.maximumDate = fechaMaximaNacimiento
        selector.minimumDate = fechaMinimaNacimiento
        selector.date = calendarioLima.date(byAdding: .year, value: -25, to: Date()) ?? fechaMaximaNacimiento
    }

    /// Mensaje del primer error de nombres, apellidos y dirección, o nil si están bien.
    static func errorLongitudes(nombres: String, apellidos: String, direccion: String) -> String? {
        if nombres.count > maxNombre { return "Los nombres pueden tener hasta \(maxNombre) caracteres." }
        if apellidos.count > maxNombre { return "Los apellidos pueden tener hasta \(maxNombre) caracteres." }
        if direccion.count > maxDireccion { return "La dirección puede tener hasta \(maxDireccion) caracteres." }
        return nil
    }
}
