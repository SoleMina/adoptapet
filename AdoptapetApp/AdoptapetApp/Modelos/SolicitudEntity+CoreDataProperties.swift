import Foundation
import CoreData

extension SolicitudEntity {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<SolicitudEntity> {
        return NSFetchRequest<SolicitudEntity>(entityName: "SolicitudEntity")
    }

    @NSManaged public var id: UUID
    @NSManaged public var idRemoto: Int64
    @NSManaged public var fecha: Date
    @NSManaged public var estado: String
    @NSManaged public var numero: Int32


    @NSManaged public var nombres: String?
    @NSManaged public var apellidos: String?
    @NSManaged public var dni: String?
    @NSManaged public var fechaNacimiento: Date?
    @NSManaged public var correo: String?
    @NSManaged public var telefono: String?
    @NSManaged public var direccion: String?

    @NSManaged public var tipoVivienda: String?
    @NSManaged public var personasHogar: Int16
    @NSManaged public var otrasMascotas: Bool

    @NSManaged public var motivo: String?
    @NSManaged public var motivoCancelacion: String?

    @NSManaged public var documentoDNI: Data?
    @NSManaged public var documentoDNINombre: String?
    @NSManaged public var documentoDomicilio: Data?
    @NSManaged public var documentoDomicilioNombre: String?

    @NSManaged public var mascota: MascotaEntity
    @NSManaged public var usuario: UsuarioEntity

}

extension SolicitudEntity : Identifiable {

}
