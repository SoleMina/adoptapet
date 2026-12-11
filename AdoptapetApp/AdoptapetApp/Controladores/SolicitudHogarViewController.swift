import UIKit
import CoreData

/// Paso 2 de 5: información del hogar.
class SolicitudHogarViewController: UIViewController {

    var borrador: SolicitudBorrador!

    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var btnContinuar: UIButton!
    @IBOutlet weak var imgMascota: UIImageView!
    @IBOutlet weak var lblMascota: UILabel!
    @IBOutlet weak var btnTipoVivienda: UIButton!
    @IBOutlet weak var txtPersonas: UITextField!
    @IBOutlet weak var scOtrasMascotas: UISegmentedControl!

    private let tiposVivienda = ["Departamento", "Casa", "Casa con jardín", "Otro"]

    override func viewDidLoad() {
        super.viewDidLoad()
        imgMascota.image = borrador.mascota.imagenMascota
        lblMascota.text = "Adoptar a \(borrador.mascota.nombre)"
        txtPersonas.text = "\(borrador.personasHogar)"
        scOtrasMascotas.selectedSegmentIndex = borrador.otrasMascotas ? 0 : 1
        // Texto blanco en la opción seleccionada (Interface Builder no tiene esta opción)
        scOtrasMascotas.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)

        // Espacio a la izquierda para el ícono de persona que está en el storyboard
        txtPersonas.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 48, height: 1))
        txtPersonas.leftViewMode = .always
        configurarMenuVivienda()
    }

    /// Lista desplegable del tipo de vivienda.
    private func configurarMenuVivienda() {
        let opciones = tiposVivienda.map { tipo in
            UIAction(title: tipo, state: tipo == borrador.tipoVivienda ? .on : .off) { [weak self] _ in
                self?.borrador.tipoVivienda = tipo
                self?.configurarMenuVivienda()
            }
        }
        btnTipoVivienda.menu = UIMenu(children: opciones)
        btnTipoVivienda.showsMenuAsPrimaryAction = true
        btnTipoVivienda.configuration?.title = borrador.tipoVivienda
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        guardarCampos()
    }

    private func guardarCampos() {
        borrador.personasHogar = Int(txtPersonas.text ?? "") ?? 0
        borrador.otrasMascotas = scOtrasMascotas.selectedSegmentIndex == 0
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
        guardarCampos()
        if borrador.personasHogar < 1 {
            let alerta = UIAlertController(title: "Dato faltante", message: "Indica cuántas personas viven en tu hogar.", preferredStyle: .alert)
            alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
            present(alerta, animated: true)
            return
        }
        performSegue(withIdentifier: "mostrarPasoMotivo", sender: nil)
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let destino = segue.destination as? SolicitudMotivoViewController {
            destino.borrador = borrador
        }
    }
}
