import UIKit
import CoreData

class PerfilViewController: UIViewController {

    @IBOutlet weak var vistaUsuario: UIView!
    @IBOutlet weak var vistaInvitado: UIView!
    @IBOutlet weak var lblIniciales: UILabel!
    @IBOutlet weak var lblNombre: UILabel!

    // Datos personales
    @IBOutlet weak var lblDatoUsuario: UILabel!
    @IBOutlet weak var lblDNI: UILabel!
    @IBOutlet weak var lblNacimiento: UILabel!
    @IBOutlet weak var lblCorreo: UILabel!
    @IBOutlet weak var lblTelefono: UILabel!
    @IBOutlet weak var lblDireccion: UILabel!

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        configurarVista()
        actualizarDesdeAPI()
    }

    /// Trae el perfil del backend (GET /api/users/me): lo editado en la web también se ve aquí.
    private func actualizarDesdeAPI() {
        guard let usuario = Sesion.usuarioActual else { return }
        UsuariosAPIService.shared.obtenerPerfil { [weak self] resultado in
            switch resultado {
            case .success(let api):
                usuario.actualizar(desde: api)
                Sesion.guardarContexto()
                self?.configurarVista()
            case .failure(let error):
                if case APIError.sesionExpirada = error { self?.mostrarErrorAPI(error) }
            }
        }
    }

    private func configurarVista() {
        guard let usuario = Sesion.usuarioActual else {
            vistaUsuario.isHidden = true
            vistaInvitado.isHidden = false
            return
        }
        vistaUsuario.isHidden = false
        vistaInvitado.isHidden = true

        lblIniciales.text = usuario.iniciales
        lblNombre.text = usuario.nombreCompleto

        lblDatoUsuario.text = usuario.usuario
        lblDNI.text = textoDato(usuario.dni)
        lblNacimiento.text = SolicitudBorrador.textoFecha(usuario.fechaNacimiento)
        lblCorreo.text = usuario.correo
        lblTelefono.text = textoDato(usuario.telefono)
        lblDireccion.text = textoDato(usuario.direccion)
    }

    /// Los datos opcionales que aún no se registran se muestran con un guion.
    private func textoDato(_ valor: String?) -> String {
        guard let valor, !valor.isEmpty else { return "—" }
        return valor
    }

    // MARK: - Acciones

    @IBAction func btnIngresar(_ sender: UIButton) {
        Navegacion.presentarLogin(desde: self)
    }

    @IBAction func btnRegistrate(_ sender: UIButton) {
        Navegacion.presentarRegistroUsuario(desde: self)
    }

    @IBAction func btnEditarDatos(_ sender: UIButton) {
        performSegue(withIdentifier: "mostrarEditarDatos", sender: nil)
    }

    /// Accesos rápidos de la cuenta.
    @IBAction func btnOpcionesCuenta(_ sender: UIButton) {
        let opciones = UIAlertController(title: "Opciones de cuenta", message: nil, preferredStyle: .actionSheet)
        opciones.addAction(UIAlertAction(title: "Mis solicitudes", style: .default) { [weak self] _ in
            self?.tabBarController?.selectedIndex = 1
        })
        opciones.addAction(UIAlertAction(title: "Explorar mascotas", style: .default) { [weak self] _ in
            self?.tabBarController?.selectedIndex = 0
        })
        opciones.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        // En iPad el action sheet necesita un punto de origen
        opciones.popoverPresentationController?.sourceView = sender
        opciones.popoverPresentationController?.sourceRect = sender.bounds
        present(opciones, animated: true)
    }

    @IBAction func btnCerrarSesion(_ sender: UIButton) {
        let alerta = UIAlertController(title: "Cerrar sesión", message: "¿Seguro que quieres salir de tu cuenta?", preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alerta.addAction(UIAlertAction(title: "Cerrar sesión", style: .destructive) { _ in
            Sesion.cerrar()
            Navegacion.mostrarBienvenida()
        })
        present(alerta, animated: true)
    }
}
