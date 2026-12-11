import Foundation
import CoreData

extension SolicitudEntity {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<SolicitudEntity> {
        return NSFetchRequest<SolicitudEntity>(entityName: "SolicitudEntity")
    }

    @NSManaged public var id: UUID
    // id de la solicitud en el backend (adoption-service); 0 = solo existe en el teléfono
    @NSManaged public var idRemoto: Int64
    @NSManaged public var fecha: Date
    // "En revisión", "Aprobada", "Completada" o "Rechazada" (el albergue lo cambia desde la web);
    // "Cancelada" cuando el adoptante cancela su solicitud desde la app
    @NSManaged public var estado: String
    @NSManaged public var numero: Int32

    // Paso 1: datos personales
    @NSManaged public var nombres: String?
    @NSManaged public var apellidos: String?
    @NSManaged public var dni: String?
    @NSManaged public var fechaNacimiento: Date?
    @NSManaged public var correo: String?
    @NSManaged public var telefono: String?
    @NSManaged public var direccion: String?

    // Paso 2: hogar
    @NSManaged public var tipoVivienda: String?
    @NSManaged public var personasHogar: Int16
    @NSManaged public var otrasMascotas: Bool

    // Paso 3: motivo
    @NSManaged public var motivo: String?
    // Motivo que escribe el adoptante al cancelar (estado "Cancelada")
    @NSManaged public var motivoCancelacion: String?

    // Paso 4: documentos
    @NSManaged public var documentoDNI: Data?
    @NSManaged public var documentoDNINombre: String?
    @NSManaged public var documentoDomicilio: Data?
    @NSManaged public var documentoDomicilioNombre: String?

    @NSManaged public var mascota: MascotaEntity
    @NSManaged public var usuario: UsuarioEntity

}

extension SolicitudEntity : Identifiable {

}
