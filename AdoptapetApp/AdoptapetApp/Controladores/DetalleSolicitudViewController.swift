import UIKit
import QuickLook
import CoreData

class DetalleSolicitudViewController: UIViewController, QLPreviewControllerDataSource {

    var solicitud: SolicitudEntity?

    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var lblNumero: UILabel!
    @IBOutlet weak var imgMascota: UIImageView!
    @IBOutlet weak var lblNombre: UILabel!
    @IBOutlet weak var lblResumen: UILabel!
    @IBOutlet weak var vistaEstado: UIView!
    @IBOutlet weak var lblEstado: UILabel!
    @IBOutlet weak var imgEstado: UIImageView!
    @IBOutlet weak var vistaEstadoIcono: UIView!
    @IBOutlet weak var imgEstadoInfo: UIImageView!
    @IBOutlet weak var lblEstadoTitulo: UILabel!
    @IBOutlet weak var lblEstadoMensaje: UILabel!
    @IBOutlet weak var lblFecha: UILabel!
    @IBOutlet weak var lblAdoptante: UILabel!
    @IBOutlet weak var lblDNI: UILabel!
    @IBOutlet weak var lblHogar: UILabel!
    @IBOutlet weak var lblMotivo: UILabel!
    @IBOutlet weak var btnCancelar: UIButton!

    private var archivoVistaPrevia: URL?

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.interactivePopGestureRecognizer?.delegate = nil
    }

    // Se actualiza al volver de "Cancelar solicitud"
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        configurarVista()
    }

    private func configurarVista() {
        guard let solicitud else { return }
        let mascota = solicitud.mascota
        lblNumero.text = solicitud.numero > 0 ? "Solicitud #\(solicitud.numero)" : "Solicitud"
        imgMascota.image = mascota.imagenMascota
        lblNombre.text = mascota.nombre
        lblResumen.text = mascota.resumen

        let colores = solicitud.coloresInsignia
        lblEstado.text = solicitud.textoInsignia
        lblEstado.textColor = colores.texto
        imgEstado.image = UIImage(systemName: solicitud.iconoInsignia)
        imgEstado.tintColor = colores.texto
        vistaEstado.backgroundColor = colores.fondo
        imgEstadoInfo.tintColor = colores.texto
        vistaEstadoIcono.backgroundColor = colores.fondo

        switch solicitud.estado {
        case "Aprobada":
            imgEstadoInfo.image = UIImage(systemName: "checkmark.circle")
            lblEstadoTitulo.text = "Aprobada"
            lblEstadoMensaje.text = "¡Felicidades! El albergue aprobó tu solicitud."
        case "Completada":
            imgEstadoInfo.image = UIImage(systemName: "pawprint.circle")
            lblEstadoTitulo.text = "Adopción completada"
            lblEstadoMensaje.text = "Los documentos de la adopción están disponibles."
        case "Rechazada":
            imgEstadoInfo.image = UIImage(systemName: "xmark.circle")
            lblEstadoTitulo.text = "No aprobada"
            lblEstadoMensaje.text = "Tu solicitud no fue aprobada esta vez."
        case "Cancelada":
            imgEstadoInfo.image = UIImage(systemName: "xmark.circle")
            lblEstadoTitulo.text = "Solicitud cancelada"
            lblEstadoMensaje.text = "Motivo: \(solicitud.motivoCancelacion ?? "—")"
        default:
            imgEstadoInfo.image = UIImage(systemName: "clock")
            lblEstadoTitulo.text = "En revisión"
            lblEstadoMensaje.text = "El albergue está evaluando tu solicitud."
        }

        lblFecha.text = solicitud.fechaCorta
        let adoptante = "\(solicitud.nombres ?? "") \(solicitud.apellidos ?? "")".trimmingCharacters(in: .whitespaces)
        lblAdoptante.text = adoptante.isEmpty ? solicitud.usuario.nombreCompleto : adoptante
        lblDNI.text = solicitud.dni ?? "—"
        lblHogar.text = solicitud.resumenHogar
        lblMotivo.text = solicitud.motivo ?? "Pendiente de completar con el albergue."
        // Solo se puede cancelar mientras está en revisión
        btnCancelar.isHidden = solicitud.estado != "En revisión"
    }

    // MARK: - Acciones

    @IBAction func btnAtras(_ sender: UIButton) {
        navigationController?.popViewController(animated: true)
    }

    @IBAction func btnVerDNI(_ sender: UIButton) {
        mostrarDocumento(solicitud?.documentoDNI, nombre: solicitud?.documentoDNINombre)
    }

    @IBAction func btnVerDomicilio(_ sender: UIButton) {
        mostrarDocumento(solicitud?.documentoDomicilio, nombre: solicitud?.documentoDomicilioNombre)
    }

    /// Abre "Cancelar solicitud", donde el adoptante escribe el motivo.
    @IBAction func btnCancelarSolicitud(_ sender: UIButton) {
        performSegue(withIdentifier: "mostrarCancelarSolicitud", sender: solicitud)
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let destino = segue.destination as? CancelarSolicitudViewController {
            destino.solicitud = sender as? SolicitudEntity
        }
    }

    // MARK: - Documentos

    private func mostrarDocumento(_ datos: Data?, nombre: String?) {
        guard let datos, let nombre else {
            let alerta = UIAlertController(title: "Sin archivo", message: "Este documento no está disponible.", preferredStyle: .alert)
            alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
            present(alerta, animated: true)
            return
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(nombre)
        try? datos.write(to: url)
        archivoVistaPrevia = url
        let vistaPrevia = QLPreviewController()
        vistaPrevia.dataSource = self
        present(vistaPrevia, animated: true)
    }

    func numberOfPreviewItems(in controller: QLPreviewController) -> Int {
        archivoVistaPrevia == nil ? 0 : 1
    }

    func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
        archivoVistaPrevia! as NSURL
    }
}
