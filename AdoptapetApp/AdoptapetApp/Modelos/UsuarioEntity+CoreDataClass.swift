import Foundation
import CoreData

@objc(UsuarioEntity)
public class UsuarioEntity: NSManagedObject {

    var nombreCompleto: String {
        "\(nombres) \(apellidos)"
    }

    // Iniciales para el avatar del perfil: "Karina Prado" -> "KP"
    var iniciales: String {
        let primera = nombres.first.map { String($0) } ?? ""
        let segunda = apellidos.first.map { String($0) } ?? ""
        return (primera + segunda).uppercased()
    }
}
