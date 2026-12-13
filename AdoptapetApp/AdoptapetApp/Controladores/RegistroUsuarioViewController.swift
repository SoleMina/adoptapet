import UIKit
import CoreData

class RegistroUsuarioViewController: UIViewController {

    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var txtNombres: UITextField!
    @IBOutlet weak var txtApellidos: UITextField!
    @IBOutlet weak var txtUsuario: UITextField!
    @IBOutlet weak var txtCorreo: UITextField!
    @IBOutlet weak var txtContrasena: UITextField!
    @IBOutlet weak var btnTerminos: UIButton!

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.interactivePopGestureRecognizer?.delegate = nil
        observarTeclado()
    }

    @IBAction func btnAtras(_ sender: UIButton) {
        regresar()
    }

    @IBAction func btnAceptarTerminos(_ sender: UIButton) {
        btnTerminos.isSelected.toggle()
    }

    @IBAction func btnCrearCuenta(_ sender: UIButton) {
        view.endEditing(true)

        let nombres = limpiar(txtNombres)
        let apellidos = limpiar(txtApellidos)
        let usuario = limpiar(txtUsuario).lowercased()
        let correo = limpiar(txtCorreo).lowercased()
        let contrasena = txtContrasena.text ?? ""

        if nombres.isEmpty || apellidos.isEmpty || usuario.isEmpty || correo.isEmpty || contrasena.isEmpty {
            mostrarAlerta(titulo: "Datos faltantes", mensaje: "Completa todos los campos para crear tu cuenta.")
            return
        }
        if let error = ValidacionDatos.errorLongitudes(nombres: nombres, apellidos: apellidos, direccion: "") {
            mostrarAlerta(titulo: "Dato muy largo", mensaje: error)
            return
        }
        if usuario.range(of: "^[a-z0-9._-]{3,50}$", options: .regularExpression) == nil {
            mostrarAlerta(titulo: "Usuario inválido", mensaje: "Usa de 3 a 50 letras, números, punto, guion o guion bajo (sin espacios).")
            return
        }
        if !correo.contains("@") || !correo.contains(".") {
            mostrarAlerta(titulo: "Correo inválido", mensaje: "Ingresa un correo electrónico válido.")
            return
        }
        if contrasena.count < 6 {
            mostrarAlerta(titulo: "Contraseña muy corta", mensaje: "La contraseña debe tener al menos 6 caracteres.")
            return
        }
        if !btnTerminos.isSelected {
            mostrarAlerta(titulo: "Términos y condiciones", mensaje: "Debes aceptar los términos y la política de privacidad.")
            return
        }
        guard AuthService.shared.authDisponible else {
            mostrarAlerta(titulo: "Registro no disponible",
                          mensaje: "Firebase Auth no está configurado en esta versión de la app. Crea tu cuenta en la web de AdoptaPet e ingresa con tu usuario.")
            return
        }

        // 1. Firebase crea la cuenta (guarda la contraseña)
        // 2. El backend crea el adoptante con el uid de Firebase y devuelve su JWT
        let titulo = sender.title(for: .normal) ?? "Crear cuenta"
        mostrarCargando(sender, true, texto: "Creando cuenta…", original: titulo)
        AuthService.shared.registrar(email: correo, password: contrasena) { [weak self] resultado in
            switch resultado {
            case .success:
                AuthService.shared.iniciarSesionBackend(usuario: usuario, nombres: nombres, apellidos: apellidos) { resultado in
                    guard let self else { return }
                    self.mostrarCargando(sender, false, texto: "", original: titulo)
                    switch resultado {
                    case .success(let respuesta):
                        Sesion.iniciar(con: respuesta)
                        self.mostrarBienvenida(nombres)
                    case .failure(let error):
                        // El backend no aceptó la cuenta: se deshace en Firebase para poder reintentar
                        AuthService.shared.eliminarUsuarioActual()
                        self.mostrarErrorAPI(error, titulo: "No pudimos crear tu cuenta")
                    }
                }
            case .failure(let error):
                guard let self else { return }
                self.mostrarCargando(sender, false, texto: "", original: titulo)
                self.mostrarErrorAPI(error, titulo: "No pudimos crear tu cuenta")
            }
        }
    }

    private func mostrarBienvenida(_ nombres: String) {
        mostrarAlerta(titulo: "¡Bienvenido, \(nombres)!", mensaje: "Tu cuenta fue creada correctamente.") { [weak self] in
            guard let self else { return }
            if self.esModal {
                self.dismiss(animated: true)
            } else {
                Navegacion.mostrarPrincipal()
            }
        }
    }

    @IBAction func btnIniciaSesion(_ sender: UIButton) {
        // Si venimos del login, regresamos; si no, abrimos el login.
        if let pila = navigationController?.viewControllers, pila.count >= 2, pila[pila.count - 2] is LoginViewController {
            navigationController?.popViewController(animated: true)
        } else if let login = storyboard?.instantiateViewController(withIdentifier: Navegacion.idLogin) {
            navigationController?.pushViewController(login, animated: true)
        }
    }

    private func limpiar(_ campo: UITextField) -> String {
        campo.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    // MARK: - Ayudantes

    private var esModal: Bool {
        presentingViewController != nil
    }

    private func mostrarAlerta(titulo: String, mensaje: String, alAceptar: (() -> Void)? = nil) {
        let alerta = UIAlertController(title: titulo, message: mensaje, preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "Aceptar", style: .default) { _ in alAceptar?() })
        present(alerta, animated: true)
    }


    private func regresar() {
        if let nav = navigationController, nav.viewControllers.count > 1 {
            nav.popViewController(animated: true)
        } else {
            dismiss(animated: true)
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
            alto = max(0, view.bounds.maxY - view.convert(marco, from: nil).minY - view.safeAreaInsets.bottom)
        }
        scrollView.contentInset.bottom = alto
        scrollView.verticalScrollIndicatorInsets.bottom = alto
    }
}
