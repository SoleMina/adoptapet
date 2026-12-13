import UIKit
import CoreData

// Paso 1 de 5: datos personales del adoptante.
class SolicitudDatosViewController: UIViewController, UITextFieldDelegate {

    var borrador: SolicitudBorrador!

    @IBOutlet weak var btnContinuar: UIButton!
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var imgMascota: UIImageView!
    @IBOutlet weak var lblMascota: UILabel!
    @IBOutlet weak var txtNombres: UITextField!
    @IBOutlet weak var txtApellidos: UITextField!
    @IBOutlet weak var segDocumento: UISegmentedControl!
    @IBOutlet weak var txtDNI: UITextField!
    @IBOutlet weak var txtFechaNacimiento: UITextField!
    @IBOutlet weak var txtCorreo: UITextField!
    @IBOutlet weak var txtTelefono: UITextField!
    @IBOutlet weak var txtDireccion: UITextField!

    private let selectorFecha = UIDatePicker()

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.interactivePopGestureRecognizer?.delegate = nil
        observarTeclado()
        configurarSelectorFecha()
        txtFechaNacimiento.delegate = self

        imgMascota.image = borrador.mascota.imagenMascota
        lblMascota.text = "Adoptar a \(borrador.mascota.nombre)"
        txtNombres.text = borrador.nombres
        txtApellidos.text = borrador.apellidos
        configurarDocumento(borrador.documentoTipo)
        txtDNI.text = borrador.dni
        txtCorreo.text = borrador.correo
        txtTelefono.text = borrador.telefono
        txtDireccion.text = borrador.direccion
        if let fecha = borrador.fechaNacimiento {
            selectorFecha.date = fecha
            txtFechaNacimiento.text = SolicitudBorrador.textoFecha(fecha)
        }
    }

    // La fecha se elige con un UIDatePicker en lugar del teclado.
    private func configurarSelectorFecha() {
        // Solo mayores de 18 (y menores de 120) años, contados en hora de Lima como en el backend.
        ValidacionDatos.configurar(selectorFecha)
        selectorFecha.addTarget(self, action: #selector(fechaCambio), for: .valueChanged)
        txtFechaNacimiento.inputView = selectorFecha

        let barra = UIToolbar()
        barra.sizeToFit()
        barra.items = [UIBarButtonItem(systemItem: .flexibleSpace),
                       UIBarButtonItem(title: "Listo", style: .prominent, target: self, action: #selector(cerrarFecha))]
        txtFechaNacimiento.inputAccessoryView = barra
    }

    @objc private func fechaCambio() {
        borrador.fechaNacimiento = selectorFecha.date
        txtFechaNacimiento.text = SolicitudBorrador.textoFecha(selectorFecha.date)
    }

    @objc private func cerrarFecha() {
        fechaCambio()
        view.endEditing(true)
    }

    func textFieldDidBeginEditing(_ textField: UITextField) {
        if textField == txtFechaNacimiento, txtFechaNacimiento.text?.isEmpty ?? true {
            fechaCambio()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        guardarCampos()
    }

    private func guardarCampos() {
        borrador.nombres = limpiar(txtNombres)
        borrador.apellidos = limpiar(txtApellidos)
        borrador.documentoTipo = documentoSeleccionado
        borrador.dni = DocumentoIdentidad.normalizar(txtDNI.text ?? "")
        borrador.correo = limpiar(txtCorreo).lowercased()
        borrador.telefono = limpiar(txtTelefono)
        borrador.direccion = limpiar(txtDireccion)
    }

    // MARK: - Documento de identidad

    private var documentoSeleccionado: DocumentoIdentidad {
        DocumentoIdentidad.allCases[max(0, segDocumento.selectedSegmentIndex)]
    }

    private func configurarDocumento(_ tipo: DocumentoIdentidad) {
        segDocumento.selectedSegmentIndex = tipo.indice
        segDocumento.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        segDocumento.addTarget(self, action: #selector(documentoCambio), for: .valueChanged)
        tipo.configurar(txtDNI)
    }

    @objc private func documentoCambio() {
        documentoSeleccionado.configurar(txtDNI)
    }

    // MARK: - Acciones

    @IBAction func btnAtras(_ sender: UIButton) {
        navigationController?.popViewController(animated: true)
    }

    @IBAction func btnContinuar(_ sender: UIButton) {
        view.endEditing(true)
        guardarCampos()

        if borrador.nombres.isEmpty || borrador.apellidos.isEmpty || borrador.dni.isEmpty || borrador.correo.isEmpty
            || borrador.telefono.isEmpty || borrador.direccion.isEmpty || borrador.fechaNacimiento == nil {
            mostrarAlerta(titulo: "Datos faltantes", mensaje: "Completa todos tus datos personales para continuar.")
            return
        }
        if let error = ValidacionDatos.errorLongitudes(nombres: borrador.nombres, apellidos: borrador.apellidos,
                                                        direccion: borrador.direccion) {
            mostrarAlerta(titulo: "Dato muy largo", mensaje: error)
            return
        }
        if !borrador.documentoTipo.esValido(borrador.dni) {
            mostrarAlerta(titulo: "Documento inválido", mensaje: borrador.documentoTipo.mensaje)
            return
        }
        if !borrador.correo.contains("@") || !borrador.correo.contains(".") {
            mostrarAlerta(titulo: "Correo inválido", mensaje: "Ingresa un correo electrónico válido.")
            return
        }
        if !ValidacionDatos.telefonoValido(borrador.telefono) {
            mostrarAlerta(titulo: "Teléfono inválido", mensaje: "El teléfono debe tener 9 dígitos.")
            return
        }
        if let fecha = borrador.fechaNacimiento, !ValidacionDatos.esMayorDeEdad(fecha) {
            mostrarAlerta(titulo: "Edad mínima", mensaje: "Debes ser mayor de 18 años para adoptar.")
            return
        }
        performSegue(withIdentifier: "mostrarPasoHogar", sender: nil)
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let destino = segue.destination as? SolicitudHogarViewController {
            destino.borrador = borrador
        }
    }

    // MARK: - Ayudantes

    private func limpiar(_ campo: UITextField) -> String {
        campo.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private func mostrarAlerta(titulo: String, mensaje: String) {
        let alerta = UIAlertController(title: titulo, message: mensaje, preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
        present(alerta, animated: true)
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
