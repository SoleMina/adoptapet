import UIKit

extension UIViewController {

    /// Muestra un error del API. Si la sesión expiró, la cierra y abre el login.
    func mostrarErrorAPI(_ error: Error, titulo: String = "No se pudo completar") {
        if case APIError.sesionExpirada = error {
            Sesion.cerrar()
            let alerta = UIAlertController(title: "Sesión expirada", message: error.localizedDescription, preferredStyle: .alert)
            alerta.addAction(UIAlertAction(title: "Iniciar sesión", style: .default) { [weak self] _ in
                guard let self else { return }
                Navegacion.presentarLogin(desde: self)
            })
            present(alerta, animated: true)
            return
        }
        let alerta = UIAlertController(title: titulo, message: error.localizedDescription, preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
        present(alerta, animated: true)
    }

    /// Bloquea un botón mientras responde el servidor ("Ingresando…") y devuelve su título original al terminar.
    func mostrarCargando(_ boton: UIButton, _ cargando: Bool, texto: String, original: String) {
        boton.isEnabled = !cargando
        boton.setTitle(cargando ? texto : original, for: .normal)
        if boton.configuration != nil { boton.configuration?.title = cargando ? texto : original }
        view.isUserInteractionEnabled = !cargando
    }
}
