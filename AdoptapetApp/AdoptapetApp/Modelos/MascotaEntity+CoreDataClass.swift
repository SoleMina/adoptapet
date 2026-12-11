import Foundation
import CoreData
import UIKit

@objc(MascotaEntity)
public class MascotaEntity: NSManagedObject {

    var imagenMascota: UIImage? {
        if let fotoData, let foto = UIImage(data: fotoData) {
            return foto
        }
        if let imagen, let asset = UIImage(named: imagen) {
            return asset
        }
        return UIImage(systemName: "pawprint.fill")
    }


    var resumen: String {
        "\(sexo) · \(edad)"
    }
}
