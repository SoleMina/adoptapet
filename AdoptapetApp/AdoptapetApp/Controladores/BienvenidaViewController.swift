import UIKit

class BienvenidaViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
    }

    @IBAction func btnExplorarMascotas(_ sender: UIButton) {
        Navegacion.mostrarPrincipal()
    }

    @IBAction func btnIniciarSesion(_ sender: UIButton) {
        performSegue(withIdentifier: "mostrarLogin", sender: nil)
    }

    @IBAction func btnRegistrate(_ sender: UIButton) {
        performSegue(withIdentifier: "mostrarRegistroUsuario", sender: nil)
    }
}
