import UIKit
import CoreData

class SolicitudEnviadaViewController: UIViewController {

    var solicitud: SolicitudEntity?

    @IBOutlet weak var imgMascota: UIImageView!
    @IBOutlet weak var lblNombre: UILabel!
    @IBOutlet weak var lblMensaje: UILabel!

    override func viewDidLoad() {
        super.viewDidLoad()
        guard let mascota = solicitud?.mascota else { return }
        imgMascota.image = mascota.imagenMascota
        lblNombre.text = mascota.nombre
        lblMensaje.text = "Tu solicitud para adoptar a \(mascota.nombre) fue enviada correctamente."
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        navigationController?.interactivePopGestureRecognizer?.isEnabled = false
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.interactivePopGestureRecognizer?.isEnabled = true
    }

    // MARK: - Acciones

    @IBAction func btnVerSolicitudes(_ sender: UIButton) {
        let tab = tabBarController
        navigationController?.popToRootViewController(animated: false)
        tab?.selectedIndex = 1
    }

    @IBAction func btnVolverCatalogo(_ sender: UIButton) {
        navigationController?.popToRootViewController(animated: true)
    }
}
