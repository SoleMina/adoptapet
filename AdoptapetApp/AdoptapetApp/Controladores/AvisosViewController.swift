import UIKit
import CoreData

class AvisosViewController: UIViewController, UITableViewDelegate, UITableViewDataSource {

    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var vistaAvatar: UIView!
    @IBOutlet weak var lblIniciales: UILabel!
    // Fuerte: vive en la barra de la escena y solo entra a la jerarquía como fondo de la tabla.
    @IBOutlet var vistaVacia: UIView!
    @IBOutlet weak var lblVacioTitulo: UILabel!
    @IBOutlet weak var lblVacioMensaje: UILabel!
    @IBOutlet weak var btnVacio: UIButton!

    
    private struct Aviso {
        let id: String
        let icono: String
        let titulo: String
        let mensaje: String
        let solicitud: SolicitudEntity
    }

    private var avisos: [Aviso] = []
    private var leidos: Set<String> = []

    private var claveLeidos: String {
        "avisosLeidos_\(Sesion.usuarioActual?.usuario ?? "")"
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.delegate = self
        tableView.dataSource = self
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        cargarAvisos()
        // Los avisos salen de los estados de las solicitudes: se actualizan desde el backend
        guard let usuario = Sesion.usuarioActual else { return }
        SolicitudesAPIService.shared.sincronizar(usuario: usuario) { [weak self] error in
            if let error {
                if case APIError.sesionExpirada = error { self?.mostrarErrorAPI(error) }
                return
            }
            self?.cargarAvisos()
        }
    }

    private func cargarAvisos() {
        avisos = []
        guard let usuario = Sesion.usuarioActual else {
            vistaAvatar.alpha = 0
            lblVacioTitulo.text = "Sin avisos por ahora"
            lblVacioMensaje.text = "Inicia sesión para recibir novedades sobre tus solicitudes."
            btnVacio.setTitle("Ingresar", for: .normal)
            actualizarVista()
            return
        }
        vistaAvatar.alpha = 1
        lblIniciales.text = usuario.iniciales
        leidos = Set(UserDefaults.standard.stringArray(forKey: claveLeidos) ?? [])

        let request: NSFetchRequest<SolicitudEntity> = SolicitudEntity.fetchRequest()
        request.predicate = NSPredicate(format: "usuario == %@", usuario)
        request.sortDescriptors = [NSSortDescriptor(key: "fecha", ascending: false)]
        
        let solicitudes = (try? Sesion.contexto.fetch(request)) ?? []
        for solicitud in solicitudes {
            avisos += avisosDe(solicitud).reversed()
        }

        lblVacioTitulo.text = "Aún no tienes avisos"
        lblVacioMensaje.text = "Cuando envíes una solicitud de adopción, te avisaremos aquí."
        btnVacio.setTitle("Explorar mascotas", for: .normal)
        actualizarVista()
    }

    //  Novedades de una solicitud según su estado (el albergue lo cambia desde la web)
    private func avisosDe(_ solicitud: SolicitudEntity) -> [Aviso] {
        let id = solicitud.id.uuidString
        let nombre = solicitud.mascota.nombre
        var lista = [Aviso(id: "\(id)-recibida", icono: "text.document", titulo: "Solicitud recibida",
                           mensaje: "Recibimos tu solicitud para adoptar a \(nombre).", solicitud: solicitud)]
        switch solicitud.estado {
        case "Aprobada", "Completada":
            lista.append(Aviso(id: "\(id)-aprobada", icono: "checkmark.circle", titulo: "Solicitud aprobada",
                               mensaje: "Tu solicitud para adoptar a \(nombre) fue aprobada.", solicitud: solicitud))
            if solicitud.estado == "Completada" {
                lista.append(Aviso(id: "\(id)-completada", icono: "pawprint.fill", titulo: "Adopción completada",
                                   mensaje: "Los documentos de la adopción de \(nombre) están disponibles.", solicitud: solicitud))
            }
        case "Rechazada":
            lista.append(Aviso(id: "\(id)-rechazada", icono: "xmark.circle", titulo: "Solicitud no aprobada",
                               mensaje: "Tu solicitud para adoptar a \(nombre) no fue aprobada esta vez.", solicitud: solicitud))
        case "Cancelada":
            lista.append(Aviso(id: "\(id)-cancelada", icono: "xmark.circle", titulo: "Solicitud cancelada",
                               mensaje: "Cancelaste tu solicitud para adoptar a \(nombre).", solicitud: solicitud))
        default:
            break
        }
        return lista
    }

    private func actualizarVista() {
        tableView.backgroundView = avisos.isEmpty ? vistaVacia : nil
        tableView.reloadData()
    }

    private func marcarLeido(_ aviso: Aviso) {
        leidos.insert(aviso.id)
        UserDefaults.standard.set(Array(leidos), forKey: claveLeidos)
    }

    // MARK: - Acciones

    @IBAction func btnEstadoVacio(_ sender: UIButton) {
        if Sesion.haySesion {
            tabBarController?.selectedIndex = 0
        } else {
            Navegacion.presentarLogin(desde: self)
        }
    }

    // MARK: - UITableViewDataSource

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        avisos.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        let cell = tableView.dequeueReusableCell(withIdentifier: "AvisoCell", for: indexPath) as! AvisoTableViewCell
        let aviso = avisos[indexPath.row]
        cell.configurar(icono: aviso.icono, titulo: aviso.titulo, mensaje: aviso.mensaje,
                        numero: aviso.solicitud.numero, leido: leidos.contains(aviso.id))
        return cell
    }

    // MARK: - UITableViewDelegate

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let aviso = avisos[indexPath.row]
        marcarLeido(aviso)
        performSegue(withIdentifier: "mostrarDetalleSolicitud", sender: aviso.solicitud)
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "mostrarDetalleSolicitud",
           let destino = segue.destination as? DetalleSolicitudViewController,
           let solicitud = sender as? SolicitudEntity {
            destino.solicitud = solicitud
        }
    }
}

// MARK: - Celda prototipo (diseñada en el Storyboard)

class AvisoTableViewCell: UITableViewCell {

    @IBOutlet weak var vistaTarjeta: UIView!
    @IBOutlet weak var imgIcono: UIImageView!
    @IBOutlet weak var lblTitulo: UILabel!
    @IBOutlet weak var vistaNoLeido: UIView!
    @IBOutlet weak var lblMensaje: UILabel!
    @IBOutlet weak var lblSolicitud: UILabel!

    func configurar(icono: String, titulo: String, mensaje: String, numero: Int32, leido: Bool) {
        imgIcono.image = UIImage(systemName: icono)
        lblTitulo.text = titulo
        lblMensaje.text = mensaje
        lblSolicitud.text = numero > 0 ? "Solicitud #\(numero)" : ""
        vistaNoLeido.isHidden = leido
        vistaTarjeta.backgroundColor = leido ? .white : UIColor(red: 0.96, green: 0.94, blue: 1.00, alpha: 1)
    }
}
