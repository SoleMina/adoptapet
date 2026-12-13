import UIKit
import CoreData

class SolicitudRevisarViewController: UIViewController {

    var borrador: SolicitudBorrador!

    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var imgMascota: UIImageView!
    @IBOutlet weak var lblMascota: UILabel!
    @IBOutlet weak var lblNombre: UILabel!
    @IBOutlet weak var lblDNI: UILabel!
    @IBOutlet weak var lblNacimiento: UILabel!
    @IBOutlet weak var lblCorreo: UILabel!
    @IBOutlet weak var lblTelefono: UILabel!
    @IBOutlet weak var lblDireccion: UILabel!
    @IBOutlet weak var lblHogar: UILabel!
    @IBOutlet weak var lblMotivo: UILabel!
    @IBOutlet weak var btnContinuar: UIButton!

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        imgMascota.image = borrador.mascota.imagenMascota
        lblMascota.text = "Adoptar a \(borrador.mascota.nombre)"
        lblNombre.text = "\(borrador.nombres) \(borrador.apellidos)"
        // Con DNI basta el número; con CE o pasaporte se indica el tipo
        lblDNI.text = borrador.documentoTipo == .dni ? borrador.dni : "\(borrador.documentoTipo.nombre): \(borrador.dni)"
        lblNacimiento.text = SolicitudBorrador.textoFecha(borrador.fechaNacimiento)
        lblCorreo.text = borrador.correo
        lblTelefono.text = borrador.telefono
        lblDireccion.text = borrador.direccion
        lblHogar.text = borrador.resumenHogar
        lblMotivo.text = borrador.motivo
    }

    private func volver<T: UIViewController>(a tipo: T.Type) {
        if let paso = navigationController?.viewControllers.first(where: { $0 is T }) {
            navigationController?.popToViewController(paso, animated: true)
        }
    }

    // MARK: - Acciones

    @IBAction func btnAtras(_ sender: UIButton) {
        navigationController?.popViewController(animated: true)
    }

    @IBAction func btnAnterior(_ sender: UIButton) {
        navigationController?.popViewController(animated: true)
    }

    @IBAction func btnEditarDatos(_ sender: UIButton) {
        volver(a: SolicitudDatosViewController.self)
    }

    @IBAction func btnEditarHogar(_ sender: UIButton) {
        volver(a: SolicitudHogarViewController.self)
    }

    @IBAction func btnEditarMotivo(_ sender: UIButton) {
        volver(a: SolicitudMotivoViewController.self)
    }

    @IBAction func btnEditarDocumentos(_ sender: UIButton) {
        volver(a: SolicitudDocumentosViewController.self)
    }

    // Botón "Enviar solicitud".
    @IBAction func btnContinuar(_ sender: UIButton) {
        guard let usuario = Sesion.usuarioActual else { return }
        mostrarEnviando(true)

        // 1. Los datos personales (paso 1) se guardan en el perfil: PUT /api/users/me
        // 2. La solicitud y sus documentos se envían al albergue: POST /api/applications (multipart)
        // URLSession trabaja en segundo plano y las respuestas llegan al hilo principal.
        let perfil = PerfilPeticion(email: borrador.correo, firstName: borrador.nombres, lastName: borrador.apellidos,
                                    documentType: borrador.documentoTipo.rawValue, dni: borrador.dni, birthDate: APIService.textoFechaAPI(borrador.fechaNacimiento ?? Date()),
                                    phone: borrador.telefono, address: borrador.direccion.isEmpty ? nil : borrador.direccion)
        UsuariosAPIService.shared.actualizarPerfil(perfil) { [weak self] resultado in
            guard let self else { return }
            switch resultado {
            case .success(let usuarioAPI):
                usuario.actualizar(desde: usuarioAPI)
                Sesion.guardarContexto()
                self.enviarSolicitud(usuario: usuario)
            case .failure(let error):
                self.mostrarEnviando(false)
                self.mostrarErrorAPI(error, titulo: "No se pudo enviar")
            }
        }
    }

    private func enviarSolicitud(usuario: UsuarioEntity) {
        SolicitudesAPIService.shared.enviar(borrador) { [weak self] resultado in
            guard let self else { return }
            self.mostrarEnviando(false)
            switch resultado {
            case .success(let solicitudAPI):
                // Core Data guarda una copia para verla en Mis solicitudes aunque no haya conexión
                let solicitud = self.borrador.guardar(usuario: usuario)
                solicitud.actualizar(desde: solicitudAPI)
                Sesion.guardarContexto()
                self.performSegue(withIdentifier: "mostrarSolicitudEnviada", sender: solicitud)
            case .failure(let error):
                self.mostrarErrorAPI(error, titulo: "No se pudo enviar")
            }
        }
    }

    // Bloquea la pantalla mientras se envía para evitar envíos dobles.
    private func mostrarEnviando(_ enviando: Bool) {
        btnContinuar.isEnabled = !enviando
        btnContinuar.setTitle(enviando ? "Enviando…" : "Enviar solicitud", for: .normal)
        view.isUserInteractionEnabled = !enviando
        navigationController?.interactivePopGestureRecognizer?.isEnabled = !enviando
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let destino = segue.destination as? SolicitudEnviadaViewController {
            destino.solicitud = sender as? SolicitudEntity
        }
    }
}
