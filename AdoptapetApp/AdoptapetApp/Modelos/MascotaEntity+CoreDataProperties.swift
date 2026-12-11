import Foundation
import CoreData

extension MascotaEntity {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<MascotaEntity> {
        return NSFetchRequest<MascotaEntity>(entityName: "MascotaEntity")
    }

    @NSManaged public var id: UUID
    // id de la mascota en el backend (pet-service); 0 = solo existe en el teléfono
    @NSManaged public var idRemoto: Int64
    @NSManaged public var nombre: String
    @NSManaged public var especie: String
    @NSManaged public var sexo: String
    @NSManaged public var edad: String
    @NSManaged public var tamano: String
    @NSManaged public var raza: String?
    @NSManaged public var descripcion: String
    @NSManaged public var salud: String
    @NSManaged public var estado: String
    @NSManaged public var imagen: String?
    // Ruta de la foto en el backend; la imagen descargada se guarda en fotoData
    @NSManaged public var imagenURL: String?
    @NSManaged public var fotoData: Data?
    @NSManaged public var fechaRegistro: Date
    @NSManaged public var solicitudes: NSSet?

}

extension MascotaEntity : Identifiable {

}
