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
            mostrarAlerta(titulo: "Datos faltantes", mensaje: "Ingresa tu correo y tu contraseña.")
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
