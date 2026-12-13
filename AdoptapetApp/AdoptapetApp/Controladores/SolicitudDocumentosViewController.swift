import UIKit
import CoreData
import UniformTypeIdentifiers
import PhotosUI

// Paso 4 de 5: documento de identidad y comprobante de domicilio.
// Cada documento se puede elegir de la fototeca, tomar con la cámara o buscar en Archivos (PDF o imagen).
class SolicitudDocumentosViewController: UIViewController, UIDocumentPickerDelegate, PHPickerViewControllerDelegate,
                                         UIImagePickerControllerDelegate, UINavigationControllerDelegate {

    /// Límite del backend por archivo.
    nonisolated private static let tamanoMaximo = 5 * 1024 * 1024

    var borrador: SolicitudBorrador!

    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var imgMascota: UIImageView!
    @IBOutlet weak var lblMascota: UILabel!
    @IBOutlet weak var lblArchivoDNI: UILabel!
    @IBOutlet weak var lblArchivoDomicilio: UILabel!
    @IBOutlet weak var btnContinuar: UIButton!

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

    /// Menú con las tres fuentes del documento.
    private func elegirOrigen(desde boton: UIButton) {
        let menu = UIAlertController(title: eligiendoDNI ? "Documento de identidad" : "Comprobante de domicilio",
                                     message: "PDF, JPG o PNG · Máximo 5 MB", preferredStyle: .actionSheet)
        menu.addAction(UIAlertAction(title: "Elegir de la fototeca", style: .default) { [weak self] _ in
            self?.abrirFototeca()
        })
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            menu.addAction(UIAlertAction(title: "Tomar foto", style: .default) { [weak self] _ in
                self?.abrirCamara()
            })
        }
        menu.addAction(UIAlertAction(title: "Buscar en Archivos", style: .default) { [weak self] _ in
            self?.abrirArchivos()
        })
        menu.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        // En iPad la hoja de acciones necesita un punto de anclaje.
        menu.popoverPresentationController?.sourceView = boton
        menu.popoverPresentationController?.sourceRect = boton.bounds
        present(menu, animated: true)
    }

    private func abrirFototeca() {
        // PHPicker no necesita permiso de acceso a las fotos.
        var configuracion = PHPickerConfiguration()
        configuracion.filter = .images
        configuracion.selectionLimit = 1
        let selector = PHPickerViewController(configuration: configuracion)
        selector.delegate = self
        present(selector, animated: true)
    }

    private func abrirCamara() {
        let camara = UIImagePickerController()
        camara.sourceType = .camera
        camara.delegate = self
        present(camara, animated: true)
    }

    private func abrirArchivos() {
        let selector = UIDocumentPickerViewController(forOpeningContentTypes: [.pdf, .image], asCopy: true)
        selector.delegate = self
        present(selector, animated: true)
    }

    /// Foto de la fototeca o la cámara: se reduce y se guarda como JPG para no pasar de 5 MB.
    private func guardarFoto(_ imagen: UIImage) {
        let esDNI = eligiendoDNI
        mostrarCargando(esDNI: esDNI)
        DispatchQueue.global(qos: .userInitiated).async {
            let datos = Self.jpgParaSubir(imagen)
            DispatchQueue.main.async { [weak self] in
                self?.guardar(datos, nombre: esDNI ? "dni.jpg" : "domicilio.jpg", esDNI: esDNI)
            }
        }
    }

    nonisolated private static func jpgParaSubir(_ imagen: UIImage) -> Data? {
        let ladoMaximo: CGFloat = 2000
        let escala = min(1, ladoMaximo / max(imagen.size.width, imagen.size.height))
        let tamano = CGSize(width: imagen.size.width * escala, height: imagen.size.height * escala)
        let formato = UIGraphicsImageRendererFormat()
        formato.scale = 1
        let reducida = UIGraphicsImageRenderer(size: tamano, format: formato).image { _ in
            imagen.draw(in: CGRect(origin: .zero, size: tamano))
        }
        var calidad: CGFloat = 0.8
        var datos = reducida.jpegData(compressionQuality: calidad)
        while let actuales = datos, actuales.count > tamanoMaximo, calidad > 0.3 {
            calidad -= 0.15
            datos = reducida.jpegData(compressionQuality: calidad)
        }
        return datos
    }

    private func mostrarCargando(esDNI: Bool) {
        (esDNI ? lblArchivoDNI : lblArchivoDomicilio).text = "Cargando archivo…"
        btnContinuar.isEnabled = false
    }

    private func guardar(_ datos: Data?, nombre: String, esDNI: Bool) {
        if let datos, datos.count <= Self.tamanoMaximo {
            if esDNI {
                borrador.documentoDNI = datos
                borrador.documentoDNINombre = nombre
            } else {
                borrador.documentoDomicilio = datos
                borrador.documentoDomicilioNombre = nombre
            }
        } else {
            let mensaje = datos == nil ? "Intenta seleccionar otro documento." : "El archivo pesa más de 5 MB. Elige uno más liviano."
            let alerta = UIAlertController(title: "No se pudo usar el archivo", message: mensaje, preferredStyle: .alert)
            alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
            present(alerta, animated: true)
        }
        actualizarVista()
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
        elegirOrigen(desde: sender)
    }

    @IBAction func btnSeleccionarDomicilio(_ sender: UIButton) {
        eligiendoDNI = false
        elegirOrigen(desde: sender)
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
        mostrarCargando(esDNI: esDNI)

        DispatchQueue.global(qos: .userInitiated).async {
            let datos = try? Data(contentsOf: url)
            // La interfaz se actualiza en el hilo principal.
            DispatchQueue.main.async { [weak self] in
                self?.guardar(datos, nombre: url.lastPathComponent, esDNI: esDNI)
            }
        }
    }

    // MARK: - PHPickerViewControllerDelegate

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let proveedor = results.first?.itemProvider, proveedor.canLoadObject(ofClass: UIImage.self) else { return }
        let esDNI = eligiendoDNI
        mostrarCargando(esDNI: esDNI)
        proveedor.loadObject(ofClass: UIImage.self) { objeto, _ in
            let imagen = objeto as? UIImage
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.eligiendoDNI = esDNI
                if let imagen {
                    self.guardarFoto(imagen)
                } else {
                    self.guardar(nil, nombre: "", esDNI: esDNI)
                }
            }
        }
    }

    // MARK: - UIImagePickerControllerDelegate

    func imagePickerController(_ picker: UIImagePickerController,
                               didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        picker.dismiss(animated: true)
        if let imagen = info[.originalImage] as? UIImage {
            guardarFoto(imagen)
        }
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}
