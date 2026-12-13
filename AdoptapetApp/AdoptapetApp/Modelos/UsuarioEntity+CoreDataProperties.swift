import Foundation
import CoreData

extension UsuarioEntity {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<UsuarioEntity> {
        return NSFetchRequest<UsuarioEntity>(entityName: "UsuarioEntity")
    }

    @NSManaged public var id: UUID
    // id del usuario en el backend (user-service)
    @NSManaged public var idRemoto: Int64
    @NSManaged public var nombres: String
    @NSManaged public var apellidos: String
    @NSManaged public var usuario: String
    @NSManaged public var correo: String
    @NSManaged public var contrasena: String
    // Datos personales opcionales: se completan en "Editar datos" o al enviar una solicitud
    @NSManaged public var dni: String?
    // DNI, CE o PASSPORT (modelo v6); nil en cuentas anteriores = DNI
    @NSManaged public var documentoTipo: String?
    @NSManaged public var fechaNacimiento: Date?
    @NSManaged public var telefono: String?
    @NSManaged public var direccion: String?
    @NSManaged public var solicitudes: NSSet?

}

extension UsuarioEntity : Identifiable {

}
