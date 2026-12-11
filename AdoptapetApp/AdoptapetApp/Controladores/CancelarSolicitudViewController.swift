import UIKit
import CoreData

/// Cancelar solicitud: el adoptante escribe el motivo (obligatorio, máximo 500 caracteres).
class CancelarSolicitudViewController: UIViewController, UITextViewDelegate {

    var solicitud: SolicitudEntity!

    private let maximoCaracteres = 500

    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var imgMascota: UIImageView!
    @IBOutlet weak var lblNombre: UILabel!
    @IBOutlet weak var lblNumero: UILabel!
    @IBOutlet weak var vistaEstado: UIView!
    @IBOutlet weak var imgEstado: UIImageView!
    @IBOutlet weak var lblEstado: UILabel!
    @IBOutlet weak var txtMotivo: UITextView!
    @IBOutlet weak var lblPlaceholder: UILabel!
    @IBOutlet weak var lblContador: UILabel!
    @IBOutlet weak var btnConfirmar: UIButton!

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.interactivePopGestureRecognizer?.delegate = nil
        txtMotivo.delegate = self
        observarTeclado()

        imgMascota.image = solicitud.mascota.imagenMascota
        lblNombre.text = solicitud.mascota.nombre
        lblNumero.text = solicitud.numero > 0 ? "Solicitud #\(solicitud.numero)" : "Solicitud"
        let colores = solicitud.coloresInsignia
        lblEstado.text = solicitud.textoInsignia
        lblEstado.textColor = colores.texto
        imgEstado.image = UIImage(systemName: solicitud.iconoInsignia)
        imgEstado.tintColor = colores.texto
        vistaEstado.backgroundColor = colores.fondo
        actualizarMotivo()
    }

    // MARK: - UITextViewDelegate

    func textViewDidChange(_ textView: UITextView) {
        actualizarMotivo()
    }

    /// No deja escribir más de 500 caracteres.
    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        let actual = textView.text as NSString
        return actual.replacingCharacters(in: range, with: text).count <= maximoCaracteres
    }

    private var motivo: String {
        txtMotivo.text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Placeholder, contador y botón "Confirmar cancelación" (solo con motivo).
    private func actualizarMotivo() {
        lblPlaceholder.isHidden = !txtMotivo.text.isEmpty
        lblContador.text = "\(txtMotivo.text.count)/\(maximoCaracteres)"
        btnConfirmar.isEnabled = !motivo.isEmpty
    }

    // MARK: - Acciones

    @IBAction func btnAtras(_ sender: UIButton) {
        navigationController?.popViewController(animated: true)
    }

    @IBAction func btnVolver(_ sender: UIButton) {
        navigationController?.popViewController(animated: true)
    }

    @IBAction func btnConfirmar(_ sender: UIButton) {
        guard !motivo.isEmpty else { return }
        view.endEditing(true)
        mostrarCancelando(true)
        let motivoCancelacion = motivo

        // PUT /api/applications/{id}/withdraw: el albergue ve la cancelación en la web
        SolicitudesAPIService.shared.cancelar(idRemoto: solicitud.idRemoto, motivo: motivoCancelacion) { [weak self] resultado in
            guard let self else { return }
            self.mostrarCancelando(false)
            switch resultado {
            case .success(let solicitudAPI):
                self.solicitud.actualizar(desde: solicitudAPI)
                Sesion.guardarContexto()
                // Vuelve al detalle, que ya muestra la solicitud cancelada
                self.navigationController?.popViewController(animated: true)
            case .failure(let error):
                self.mostrarErrorAPI(error, titulo: "No se pudo cancelar")
            }
        }
    }

    /// Bloquea la pantalla mientras se cancela para evitar toques dobles.
    private func mostrarCancelando(_ cancelando: Bool) {
        btnConfirmar.isEnabled = !cancelando
        btnConfirmar.setTitle(cancelando ? "Cancelando…" : "Confirmar cancelación", for: .normal)
        view.isUserInteractionEnabled = !cancelando
        navigationController?.interactivePopGestureRecognizer?.isEnabled = !cancelando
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
