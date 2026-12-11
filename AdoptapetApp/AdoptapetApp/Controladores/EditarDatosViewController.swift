import UIKit
import CoreData

/// Editar datos: el adoptante actualiza su información personal (el usuario es de solo lectura).
class EditarDatosViewController: UIViewController, UITextFieldDelegate {

    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var txtUsuario: UITextField!
    @IBOutlet weak var txtNombres: UITextField!
    @IBOutlet weak var txtApellidos: UITextField!
    @IBOutlet weak var txtDNI: UITextField!
    @IBOutlet weak var txtFechaNacimiento: UITextField!
    @IBOutlet weak var txtCorreo: UITextField!
    @IBOutlet weak var txtTelefono: UITextField!
    @IBOutlet weak var txtDireccion: UITextField!
    @IBOutlet weak var btnGuardar: UIButton!

    private let selectorFecha = UIDatePicker()
    private var fechaNacimiento: Date?

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.interactivePopGestureRecognizer?.delegate = nil
        observarTeclado()
        configurarSelectorFecha()
        txtFechaNacimiento.delegate = self

        guard let usuario = Sesion.usuarioActual else { return }
        txtUsuario.text = usuario.usuario
        txtNombres.text = usuario.nombres
        txtApellidos.text = usuario.apellidos
        txtDNI.text = usuario.dni
        txtCorreo.text = usuario.correo
        txtTelefono.text = usuario.telefono
        txtDireccion.text = usuario.direccion
        fechaNacimiento = usuario.fechaNacimiento
        if let fecha = fechaNacimiento {
            selectorFecha.date = fecha
            txtFechaNacimiento.text = SolicitudBorrador.textoFecha(fecha)
        }
    }

    // MARK: - Fecha de nacimiento

    /// La fecha se elige con un UIDatePicker en lugar del teclado (igual que en el paso 1 de la solicitud).
    private func configurarSelectorFecha() {
        selectorFecha.datePickerMode = .date
        selectorFecha.preferredDatePickerStyle = .wheels
        selectorFecha.locale = Locale(identifier: "es_PE")
        selectorFecha.maximumDate = Date()
        selectorFecha.date = Calendar.current.date(byAdding: .year, value: -25, to: Date()) ?? Date()
        selectorFecha.addTarget(self, action: #selector(fechaCambio), for: .valueChanged)
        txtFechaNacimiento.inputView = selectorFecha

        let barra = UIToolbar()
        barra.sizeToFit()
        barra.items = [UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil),
                       UIBarButtonItem(title: "Listo", style: .prominent, target: self, action: #selector(cerrarFecha))]
        txtFechaNacimiento.inputAccessoryView = barra
    }

    @objc private func fechaCambio() {
        fechaNacimiento = selectorFecha.date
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

    // MARK: - Acciones

    @IBAction func btnAtras(_ sender: UIButton) {
        navigationController?.popViewController(animated: true)
    }

    @IBAction func btnCancelar(_ sender: UIButton) {
        navigationController?.popViewController(animated: true)
    }

    @IBAction func btnGuardar(_ sender: UIButton) {
        view.endEditing(true)
        guard let usuario = Sesion.usuarioActual else { return }

        let nombres = limpiar(txtNombres)
        let apellidos = limpiar(txtApellidos)
        let dni = limpiar(txtDNI)
        let correo = limpiar(txtCorreo).lowercased()
        let telefono = limpiar(txtTelefono)
        let direccion = limpiar(txtDireccion)

        // El backend exige todos los datos menos la dirección
        if nombres.isEmpty || apellidos.isEmpty || correo.isEmpty || dni.isEmpty || telefono.isEmpty || fechaNacimiento == nil {
            mostrarAlerta(titulo: "Datos faltantes", mensaje: "Completa nombres, apellidos, DNI, fecha de nacimiento, correo y teléfono.")
            return
        }
        if dni.count != 8 || !dni.allSatisfy(\.isNumber) {
            mostrarAlerta(titulo: "DNI inválido", mensaje: "El DNI debe tener 8 dígitos.")
            return
        }
        if !correo.contains("@") || !correo.contains(".") {
            mostrarAlerta(titulo: "Correo inválido", mensaje: "Ingresa un correo electrónico válido.")
            return
        }
        if let otro = Sesion.buscarUsuario(usuarioOCorreo: correo), otro != usuario {
            mostrarAlerta(titulo: "Correo en uso", mensaje: "Ese correo ya pertenece a otra cuenta.")
            return
        }
        if telefono.count != 9 || !telefono.allSatisfy(\.isNumber) {
            mostrarAlerta(titulo: "Teléfono inválido", mensaje: "El teléfono debe tener 9 dígitos.")
            return
        }
        if let fecha = fechaNacimiento,
           let edad = Calendar.current.dateComponents([.year], from: fecha, to: Date()).year, edad < 18 {
            mostrarAlerta(titulo: "Edad mínima", mensaje: "Debes ser mayor de edad para adoptar.")
            return
        }

        mostrarGuardando(true)
        let perfil = PerfilPeticion(email: correo, firstName: nombres, lastName: apellidos, dni: dni,
                                    birthDate: APIService.textoFechaAPI(fechaNacimiento ?? Date()), phone: telefono,
                                    address: direccion.isEmpty ? nil : direccion)

        // PUT /api/users/me: el cambio también se ve en la web
        UsuariosAPIService.shared.actualizarPerfil(perfil) { [weak self] resultado in
            guard let self else { return }
            self.mostrarGuardando(false)
            switch resultado {
            case .success(let api):
                usuario.actualizar(desde: api)
                Sesion.guardarContexto()
                // Vuelve a Mi perfil, que se actualiza en viewWillAppear
                self.navigationController?.popViewController(animated: true)
            case .failure(let error):
                self.mostrarErrorAPI(error, titulo: "No se pudo guardar")
            }
        }
    }

    // MARK: - Ayudantes

    /// Bloquea la pantalla mientras se guarda para evitar toques dobles.
    private func mostrarGuardando(_ guardando: Bool) {
        btnGuardar.isEnabled = !guardando
        btnGuardar.setTitle(guardando ? "Guardando…" : "Guardar cambios", for: .normal)
        view.isUserInteractionEnabled = !guardando
        navigationController?.interactivePopGestureRecognizer?.isEnabled = !guardando
    }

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
