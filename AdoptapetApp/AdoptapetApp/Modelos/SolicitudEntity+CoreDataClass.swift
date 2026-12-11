import Foundation
import CoreData
import UIKit

@objc(SolicitudEntity)
public class SolicitudEntity: NSManagedObject {

    var fechaTexto: String {
        let formato = DateFormatter()
        formato.locale = Locale(identifier: "es_PE")
        formato.dateFormat = "d 'de' MMMM, yyyy"
        return formato.string(from: fecha)
    }

    // Fecha en formato dd/MM/yyyy.
    var fechaCorta: String {
        SolicitudBorrador.textoFecha(fecha)
    }

    var resumenHogar: String {
        guard tipoVivienda != nil else { return "Pendiente de completar con el albergue." }
        return SolicitudBorrador.resumenHogar(tipo: tipoVivienda ?? "—", personas: Int(personasHogar), otrasMascotas: otrasMascotas)
    }

    // MARK: - Insignia de estado (Mis solicitudes, Detalle y Cancelar)

    /// Mientras el albergue la revisa, la insignia dice "Pendiente".
    var textoInsignia: String {
        estado == "En revisión" ? "Pendiente" : estado
    }

    var iconoInsignia: String {
        switch estado {
        case "Aprobada", "Completada": return "checkmark.circle.fill"
        case "Rechazada", "Cancelada": return "xmark.circle.fill"
        default: return "clock"
        }
    }

    var coloresInsignia: (texto: UIColor, fondo: UIColor) {
        switch estado {
        case "Aprobada", "Completada":
            return (UIColor(red: 0.12, green: 0.56, blue: 0.24, alpha: 1), UIColor(red: 0.86, green: 0.97, blue: 0.86, alpha: 1))
        case "Rechazada", "Cancelada":
            return (UIColor(red: 0.78, green: 0.16, blue: 0.16, alpha: 1), UIColor(red: 0.99, green: 0.89, blue: 0.89, alpha: 1))
        default:
            return (UIColor(red: 0.60, green: 0.36, blue: 0.00, alpha: 1), UIColor(red: 1.00, green: 0.95, blue: 0.79, alpha: 1))
        }
    }
}
