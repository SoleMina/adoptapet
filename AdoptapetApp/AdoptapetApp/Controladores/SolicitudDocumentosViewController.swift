import UIKit
import CoreData
import UniformTypeIdentifiers

/// Paso 4 de 5: DNI y comprobante de domicilio.
class SolicitudDocumentosViewController: UIViewController, UIDocumentPickerDelegate {

    var borrador: SolicitudBorrador!

    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var imgMascota: UIImageView!
    @IBOutlet weak var lblMascota: UILabel!
    @IBOutlet weak var lblArchivoDNI: UILabel!
    @IBOutlet weak var lblArchivoDomicilio: UILabel!
    @IBOutlet weak var btnContinuar: UIButton!

    /// true mientras se elige el DNI; false para el comprobante de domicilio.
    private var eligiendoDNI = true

    override func viewDidLoad() {
        super.viewDidLoad()
        imgMascota.image = borrador.mascota.imagenMascota
        lblMascota.text = "Adoptar a \(borrador.mascota.nombre)"
        actualizarVista()
    }

    private func actualizarVista() {
        lblArchivoDNI.text = borrador.documentoDNINombre ?? "Ningún archivo seleccionado"
        lblArchivoDomicilio.text = borrador.documentoDomicilioNombre ?? "Ningún archivo seleccionado"
        // Continuar solo con ambos documentos adjuntos
        let listo = borrador.documentoDNI != nil && borrador.documentoDomicilio != nil
        btnContinuar.isEnabled = listo
        btnContinuar.alpha = listo ? 1 : 0.4
    }

    private func abrirSelector() {
        let selector = UIDocumentPickerViewController(forOpeningContentTypes: [.pdf, .image], asCopy: true)
        selector.delegate = self
        present(selector, animated: true)
    }

    // MARK: - Acciones

    @IBAction func btnAtras(_ sender: UIButton) {
        navigationController?.popViewController(animated: true)
    }

    @IBAction func btnAnterior(_ sender: UIButton) {
        navigationController?.popViewController(animated: true)
    }

    @IBAction func btnSeleccionarDNI(_ sender: UIButton) {
        eligiendoDNI = true
        abrirSelector()
    }

    @IBAction func btnSeleccionarDomicilio(_ sender: UIButton) {
        eligiendoDNI = false
        abrirSelector()
    }

    @IBAction func btnContinuar(_ sender: UIButton) {
        performSegue(withIdentifier: "mostrarRevisarSolicitud", sender: nil)
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let destino = segue.destination as? SolicitudRevisarViewController {
            destino.borrador = borrador
        }
    }

    // MARK: - UIDocumentPickerDelegate

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { return }
        let esDNI = eligiendoDNI
        (esDNI ? lblArchivoDNI : lblArchivoDomicilio).text = "Cargando archivo…"
        btnContinuar.isEnabled = false

        // Leer un archivo grande (PDF o foto) puede tardar: se hace en segundo plano.
        DispatchQueue.global(qos: .userInitiated).async {
            let datos = try? Data(contentsOf: url)

            // La interfaz se actualiza en el hilo principal.
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                if let datos {
                    if esDNI {
                        self.borrador.documentoDNI = datos
                        self.borrador.documentoDNINombre = url.lastPathComponent
                    } else {
                        self.borrador.documentoDomicilio = datos
                        self.borrador.documentoDomicilioNombre = url.lastPathComponent
                    }
                } else {
                    let alerta = UIAlertController(title: "No se pudo leer el archivo",
                                                   message: "Intenta seleccionar otro documento.", preferredStyle: .alert)
                    alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
                    self.present(alerta, animated: true)
                }
                self.actualizarVista()
            }
        }
    }
}
