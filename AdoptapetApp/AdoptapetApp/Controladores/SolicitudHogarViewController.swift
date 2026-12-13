import UIKit
import CoreData

// Paso 2 de 5: información del hogar.
class SolicitudHogarViewController: UIViewController, UITextFieldDelegate {

    /// Límites del backend (ApplicationRequest.householdSize).
    private static let personasPermitidas = 1...30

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
        scOtrasMascotas.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        txtPersonas.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 48, height: 1))
        txtPersonas.leftViewMode = .always
        txtPersonas.delegate = self
        configurarMenuVivienda()
    }

    // Lista desplegable del tipo de vivienda.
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
        if !Self.personasPermitidas.contains(borrador.personasHogar) {
            let alerta = UIAlertController(title: "Personas en el hogar", message: "Indica entre 1 y 30 personas.", preferredStyle: .alert)
            alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
            present(alerta, animated: true)
            return
        }
        performSegue(withIdentifier: "mostrarPasoMotivo", sender: nil)
    }

    // Solo dígitos y como máximo 2 (el máximo permitido es 30).
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        guard textField == txtPersonas else { return true }
        let actual = textField.text ?? ""
        guard let rango = Range(range, in: actual) else { return false }
        let nuevo = actual.replacingCharacters(in: rango, with: string)
        return nuevo.count <= 2 && nuevo.allSatisfy { $0.isASCII && $0.isNumber }
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let destino = segue.destination as? SolicitudMotivoViewController {
            destino.borrador = borrador
        }
    }
}
