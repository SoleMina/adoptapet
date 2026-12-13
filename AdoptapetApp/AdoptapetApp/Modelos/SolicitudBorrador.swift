import UIKit
import CoreData

class SolicitudBorrador {

    let mascota: MascotaEntity

    // Paso 1
    var nombres = ""
    var apellidos = ""
    var documentoTipo = DocumentoIdentidad.dni
    var dni = ""
    var fechaNacimiento: Date?
    var correo = ""
    var telefono = ""
    var direccion = ""

    // Paso 2
    var tipoVivienda = "Departamento"
    var personasHogar = 1
    var otrasMascotas = false

    // Paso 3
    var motivo = ""

    // Paso 4
    var documentoDNI: Data?
    var documentoDNINombre: String?
    var documentoDomicilio: Data?
    var documentoDomicilioNombre: String?

    init(mascota: MascotaEntity, usuario: UsuarioEntity?) {
        self.mascota = mascota
        nombres = usuario?.nombres ?? ""
        apellidos = usuario?.apellidos ?? ""
        correo = usuario?.correo ?? ""
        // Lo que ya guardó en su perfil llega prellenado al paso 1
        documentoTipo = DocumentoIdentidad.desde(usuario?.documentoTipo)
        dni = usuario?.dni ?? ""
        fechaNacimiento = usuario?.fechaNacimiento
        telefono = usuario?.telefono ?? ""
        direccion = usuario?.direccion ?? ""
    }

    var resumenHogar: String {
        SolicitudBorrador.resumenHogar(tipo: tipoVivienda, personas: personasHogar, otrasMascotas: otrasMascotas)
    }

    /// Guarda la solicitud en Core Data con estado "En revisión".
    func guardar(usuario: UsuarioEntity) -> SolicitudEntity {
        let solicitud = SolicitudEntity(context: Sesion.contexto)
        solicitud.id = UUID()
        solicitud.numero = SolicitudBorrador.siguienteNumero()
        solicitud.fecha = Date()
        solicitud.estado = "En revisión"
        solicitud.mascota = mascota
        solicitud.usuario = usuario
        solicitud.nombres = nombres
        solicitud.apellidos = apellidos
        solicitud.dni = dni
        solicitud.fechaNacimiento = fechaNacimiento
        solicitud.correo = correo
        solicitud.telefono = telefono
        solicitud.direccion = direccion
        solicitud.tipoVivienda = tipoVivienda
        solicitud.personasHogar = Int16(personasHogar)
        solicitud.otrasMascotas = otrasMascotas
        solicitud.motivo = motivo
        solicitud.documentoDNI = documentoDNI
        solicitud.documentoDNINombre = documentoDNINombre
        solicitud.documentoDomicilio = documentoDomicilio
        solicitud.documentoDomicilioNombre = documentoDomicilioNombre
        // Completa en el perfil los datos que el usuario aún no había registrado
        if (usuario.dni ?? "").isEmpty {
            usuario.dni = dni
            usuario.documentoTipo = documentoTipo.rawValue
        }
        if usuario.fechaNacimiento == nil { usuario.fechaNacimiento = fechaNacimiento }
        if (usuario.telefono ?? "").isEmpty { usuario.telefono = telefono }
        if (usuario.direccion ?? "").isEmpty { usuario.direccion = direccion }
        Sesion.guardarContexto()
        return solicitud
    }

    // MARK: - Ayudantes

    /// Números correlativos desde #1042.
    private static func siguienteNumero() -> Int32 {
        let request: NSFetchRequest<SolicitudEntity> = SolicitudEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "numero", ascending: false)]
        request.fetchLimit = 1
        let ultimo = (try? Sesion.contexto.fetch(request).first?.numero) ?? 0
        return max(ultimo, 1041) + 1
    }

    static func textoFecha(_ fecha: Date?) -> String {
        guard let fecha else { return "—" }
        let formato = DateFormatter()
        formato.dateFormat = "dd/MM/yyyy"
        formato.timeZone = ValidacionDatos.calendarioLima.timeZone
        return formato.string(from: fecha)
    }

    static func resumenHogar(tipo: String, personas: Int, otrasMascotas: Bool) -> String {
        let textoPersonas = personas == 1 ? "1 persona" : "\(personas) personas"
        return "\(tipo) · \(textoPersonas) · \(otrasMascotas ? "Con otras mascotas" : "Sin otras mascotas")"
    }
}
