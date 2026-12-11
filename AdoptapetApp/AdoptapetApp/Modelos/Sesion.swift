import UIKit
import CoreData

enum Sesion {

    private static let claveUsuario = "usuarioActual"

    static var contexto: NSManagedObjectContext {
        (UIApplication.shared.delegate as! AppDelegate).persistentContainer.viewContext
    }

    // Usuario con sesión iniciada, o nil si está explorando como invitado.
    // Sin el JWT del backend no hay sesión (por ejemplo, cuentas creadas antes de conectar la app al API).
    static var usuarioActual: UsuarioEntity? {
        guard APIService.shared.token != nil,
              let usuario = UserDefaults.standard.string(forKey: claveUsuario) else { return nil }
        return buscarUsuario(usuarioOCorreo: usuario)
    }

    static var haySesion: Bool {
        usuarioActual != nil
    }

    /// Guarda la sesión que devolvió el backend (login o canje del token de Firebase).
    @discardableResult
    static func iniciar(con respuesta: AuthRespuesta) -> UsuarioEntity {
        let usuario = UsuarioEntity.guardar(desde: respuesta.user)
        APIService.shared.token = respuesta.token
        UserDefaults.standard.set(usuario.usuario, forKey: claveUsuario)
        return usuario
    }

    static func cerrar() {
        UserDefaults.standard.removeObject(forKey: claveUsuario)
        APIService.shared.token = nil
        AuthService.shared.cerrarSesion()
    }

    static func buscarUsuario(usuarioOCorreo: String) -> UsuarioEntity? {
        let texto = usuarioOCorreo.lowercased()
        let request: NSFetchRequest<UsuarioEntity> = UsuarioEntity.fetchRequest()
        request.predicate = NSPredicate(format: "usuario ==[c] %@ OR correo ==[c] %@", texto, texto)
        request.fetchLimit = 1
        return try? contexto.fetch(request).first
    }

    static func guardarContexto() {
        do {
            try contexto.save()
        } catch {
            print("Error al guardar en Core Data: \(error.localizedDescription)")
        }
    }
}
