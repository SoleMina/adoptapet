import UIKit
import CoreData

class DetalleMascotaViewController: UIViewController {

    var mascota: MascotaEntity?

    @IBOutlet weak var imgMascota: UIImageView!
    @IBOutlet weak var lblNombre: UILabel!
    @IBOutlet weak var lblEstado: UILabel!
    @IBOutlet weak var vistaEstado: UIView!
    @IBOutlet weak var imgSexo: UIImageView!
    @IBOutlet weak var lblSexo: UILabel!
    @IBOutlet weak var lblEdad: UILabel!
    @IBOutlet weak var lblTamano: UILabel!
    @IBOutlet weak var lblSobre: UILabel!
    @IBOutlet weak var lblDescripcion: UILabel!
    @IBOutlet weak var lblSalud: UILabel!
    @IBOutlet weak var btnQuieroAdoptar: UIButton!

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.interactivePopGestureRecognizer?.delegate = nil
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        configurarVista()
    }

    private func configurarVista() {
        guard let mascota, !mascota.isDeleted else { return }

        imgMascota.image = mascota.imagenMascota
        lblNombre.text = mascota.nombre
        let colores = colorParaEstado(mascota.estado)
        lblEstado.text = mascota.estado
        lblEstado.textColor = colores.texto
        vistaEstado.backgroundColor = colores.fondo
        imgSexo.image = UIImage(systemName: mascota.sexo == "Hembra" ? "figure.stand.dress" : "figure.stand")
        lblSexo.text = mascota.sexo
        lblEdad.text = mascota.edad
        // El backend no registra tamaño: en esa casilla se muestra la raza
        lblTamano.text = mascota.raza ?? (mascota.tamano.isEmpty ? "—" : mascota.tamano)
        lblSobre.text = "Sobre \(mascota.nombre)"
        lblDescripcion.text = mascota.descripcion
        lblSalud.text = mascota.salud

        actualizarBoton()
    }

    private func actualizarBoton() {
        guard let mascota else { return }
        var titulo = "Quiero adoptar"
        var habilitado = true

        if solicitudExistente() != nil {
            titulo = "Solicitud enviada"
            habilitado = false
        } else if mascota.estado != "Disponible" {
            titulo = "No disponible"
            habilitado = false
        }
        btnQuieroAdoptar.setTitle(titulo, for: .normal)
        btnQuieroAdoptar.isEnabled = habilitado
    }

    private func solicitudExistente() -> SolicitudEntity? {
        guard let mascota, let usuario = Sesion.usuarioActual else { return nil }
        let request: NSFetchRequest<SolicitudEntity> = SolicitudEntity.fetchRequest()
        // Solo bloquean las solicitudes activas: después de un rechazo o una cancelación se puede postular otra vez.
        request.predicate = NSPredicate(format: "mascota == %@ AND usuario == %@ AND estado IN %@", mascota, usuario,
                                        ["En revisión", "Aprobada", "Completada", "No asistió"])
        request.fetchLimit = 1
        return try? Sesion.contexto.fetch(request).first
    }

    // MARK: - Acciones

    @IBAction func btnAtras(_ sender: UIButton) {
        regresar()
    }

    @IBAction func btnQuieroAdoptar(_ sender: UIButton) {
        guard let mascota else { return }

        guard let usuario = Sesion.usuarioActual else {
            let alerta = UIAlertController(title: "Inicia sesión",
                                           message: "Para enviar una solicitud de adopción necesitas ingresar a tu cuenta.",
                                           preferredStyle: .alert)
            alerta.addAction(UIAlertAction(title: "Ahora no", style: .cancel))
            alerta.addAction(UIAlertAction(title: "Ingresar", style: .default) { [weak self] _ in
                guard let self else { return }
                Navegacion.presentarLogin(desde: self)
            })
            present(alerta, animated: true)
            return
        }

        // Abre el formulario de solicitud de adopción (5 pasos)
        performSegue(withIdentifier: "mostrarSolicitudAdopcion", sender: SolicitudBorrador(mascota: mascota, usuario: usuario))
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "mostrarSolicitudAdopcion",
           let destino = segue.destination as? SolicitudDatosViewController,
           let borrador = sender as? SolicitudBorrador {
            destino.borrador = borrador
        }
    }

    // MARK: - Ayudantes

    private func colorParaEstado(_ estado: String) -> (texto: UIColor, fondo: UIColor) {
        switch estado {
        case "En proceso":
            return (UIColor(red: 0.70, green: 0.33, blue: 0.10, alpha: 1), UIColor(red: 1.00, green: 0.91, blue: 0.86, alpha: 1))
        case "Adoptado":
            return (UIColor(red: 0.36, green: 0.12, blue: 0.84, alpha: 1), UIColor(red: 0.93, green: 0.90, blue: 0.99, alpha: 1))
        default:
            return (UIColor(red: 0.12, green: 0.56, blue: 0.24, alpha: 1), UIColor(red: 0.86, green: 0.97, blue: 0.86, alpha: 1))
        }
    }

    private func regresar() {
        if let nav = navigationController, nav.viewControllers.count > 1 {
            nav.popViewController(animated: true)
        } else {
            dismiss(animated: true)
        }
    }
}
