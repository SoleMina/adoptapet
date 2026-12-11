import UIKit
import CoreData

/// Paso 3 de 5: motivo de adopción.
class SolicitudMotivoViewController: UIViewController {

    var borrador: SolicitudBorrador!

    @IBOutlet weak var btnContinuar: UIButton!
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var imgMascota: UIImageView!
    @IBOutlet weak var lblMascota: UILabel!
    @IBOutlet weak var lblSubtitulo: UILabel!
    @IBOutlet weak var txtMotivo: UITextView!

    override func viewDidLoad() {
        super.viewDidLoad()
        observarTeclado()
        imgMascota.image = borrador.mascota.imagenMascota
        lblMascota.text = "Adoptar a \(borrador.mascota.nombre)"
        lblSubtitulo.text = "Cuéntanos por qué deseas darle un hogar a \(borrador.mascota.nombre)."
        txtMotivo.text = borrador.motivo
        txtMotivo.textContainerInset = UIEdgeInsets(top: 12, left: 8, bottom: 12, right: 8)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        borrador.motivo = txtMotivo.text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Acciones

    @IBAction func btnAtras(_ sender: UIButton) {
        navigationController?.popViewController(animated: true)
    }

    @IBAction func btnAnterior(_ sender: UIButton) {
        navigationController?.popViewController(animated: true)
    }

    @IBAction func btnContinuar(_ sender: UIButton) {
        view.endEditing(true)
        borrador.motivo = txtMotivo.text.trimmingCharacters(in: .whitespacesAndNewlines)
        if borrador.motivo.count < 10 {
            let alerta = UIAlertController(title: "Cuéntanos un poco más",
                                           message: "Escribe tu motivo de adopción (mínimo 10 caracteres).", preferredStyle: .alert)
            alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
            present(alerta, animated: true)
            return
        }
        performSegue(withIdentifier: "mostrarPasoDocumentos", sender: nil)
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let destino = segue.destination as? SolicitudDocumentosViewController {
            destino.borrador = borrador
        }
    }

    // MARK: - Teclado

    private func observarTeclado() {
        NotificationCenter.default.addObserver(self, selector: #selector(tecladoCambio(_:)),
                                               name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(tecladoCambio(_:)),
                                               name: UIResponder.keyboardWillHideNotification, object: nil)
    }

    @objc private func tecladoCambio(_ notificacion: Notification) {
        var alto: CGFloat = 0
        if notificacion.name != UIResponder.keyboardWillHideNotification,
           let marco = notificacion.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect {
            alto = max(0, scrollView.frame.maxY - view.convert(marco, from: nil).minY)
        }
        scrollView.contentInset.bottom = alto
        scrollView.verticalScrollIndicatorInsets.bottom = alto
    }
}
