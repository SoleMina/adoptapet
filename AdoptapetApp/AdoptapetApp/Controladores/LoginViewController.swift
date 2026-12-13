import UIKit
import CoreData

class LoginViewController: UIViewController {

    @IBOutlet weak var txtUsuario: UITextField!
    @IBOutlet weak var txtContrasena: UITextField!

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.interactivePopGestureRecognizer?.delegate = nil
    }

    @IBAction func btnAtras(_ sender: UIButton) {
        regresar()
    }

    @IBAction func btnIniciarSesion(_ sender: UIButton) {
        view.endEditing(true)
        let usuario = txtUsuario.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let contrasena = txtContrasena.text ?? ""

        if usuario.isEmpty || contrasena.isEmpty {
            mostrarAlerta(titulo: "Datos faltantes", mensaje: "Ingresa tu correo o usuario y tu contraseña.")
            return
        }

        let titulo = sender.title(for: .normal) ?? "Iniciar sesión"
        mostrarCargando(sender, true, texto: "Ingresando…", original: titulo)
        let terminar: (Result<AuthRespuesta, Error>) -> Void = { [weak self] resultado in
            guard let self else { return }
            self.mostrarCargando(sender, false, texto: "", original: titulo)
            switch resultado {
            case .success(let respuesta):
                Sesion.iniciar(con: respuesta)
                self.continuar()
            case .failure(let error):
                AuthService.shared.cerrarSesion()
                self.mostrarErrorAPI(error, titulo: "No pudimos ingresar")
            }
        }

        if AuthService.shared.authDisponible {
            // Firebase Auth: correo + contraseña en Firebase y luego el token se canjea en el backend
            guard usuario.contains("@") else {
                mostrarCargando(sender, false, texto: "", original: titulo)
                mostrarAlerta(titulo: "Ingresa tu correo", mensaje: "Inicia sesión con el correo con el que creaste tu cuenta.")
                return
            }
            AuthService.shared.iniciarSesion(email: usuario.lowercased(), password: contrasena) { resultado in
                switch resultado {
                case .success:
                    AuthService.shared.iniciarSesionBackend(completion: terminar)
                case .failure(let error):
                    terminar(.failure(error))
                }
            }
        } else {
            UsuariosAPIService.shared.iniciarSesion(usuario: usuario.lowercased(), contrasena: contrasena, completion: terminar)
        }
    }

    @IBAction func btnOlvidasteContrasena(_ sender: UIButton) {
        let correo = txtUsuario.text?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        guard AuthService.shared.authDisponible else {
            mostrarAlerta(titulo: "Recuperar contraseña", mensaje: "Comunícate con el albergue para restablecer tu contraseña.")
            return
        }
        guard correo.contains("@") else {
            mostrarAlerta(titulo: "Recuperar contraseña", mensaje: "Escribe tu correo arriba y vuelve a tocar \"¿Olvidaste tu contraseña?\".")
            return
        }
        // El botón queda deshabilitado mientras se envía, para no mandar varios correos.
        let titulo = sender.title(for: .normal) ?? "¿Olvidaste tu contraseña?"
        mostrarCargando(sender, true, texto: "Enviando…", original: titulo)
        AuthService.shared.enviarRecuperacion(email: correo) { [weak self] resultado in
            self?.mostrarCargando(sender, false, texto: "Enviando…", original: titulo)
            switch resultado {
            case .success:
                self?.mostrarAlerta(titulo: "Revisa tu correo", mensaje: "Te enviamos un enlace para restablecer tu contraseña a \(correo).")
            case .failure(let error):
                self?.mostrarErrorAPI(error, titulo: "No se pudo enviar el correo")
            }
        }
    }

    @IBAction func btnRegistrate(_ sender: UIButton) {
        performSegue(withIdentifier: "mostrarRegistroUsuario", sender: nil)
    }

    @IBAction func btnSeguirExplorando(_ sender: UIButton) {
        continuar()
    }

    private func continuar() {
        if esModal {
            dismiss(animated: true)
        } else {
            Navegacion.mostrarPrincipal()
        }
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
}
