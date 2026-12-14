import UIKit
import CoreData

class SolicitudesViewController: UIViewController, UITableViewDelegate, UITableViewDataSource {

    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var vistaAvatar: UIView!
    @IBOutlet weak var lblIniciales: UILabel!
    // Fuerte: vive en la barra de la escena y solo entra a la jerarquía como fondo de la tabla.
    @IBOutlet var vistaVacia: UIView!
    @IBOutlet weak var lblVacioTitulo: UILabel!
    @IBOutlet weak var lblVacioMensaje: UILabel!
    @IBOutlet weak var btnVacio: UIButton!

    private var solicitudes: [SolicitudEntity] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.delegate = self
        tableView.dataSource = self
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        cargarSolicitudes()
        sincronizarSolicitudes()
    }

    // Actualiza los estados desde el backend (lo que el albergue aprobó o rechazó en la web).
    private func sincronizarSolicitudes() {
        guard let usuario = Sesion.usuarioActual else { return }
        SolicitudesAPIService.shared.sincronizar(usuario: usuario) { [weak self] error in
            guard let self else { return }
            if let error {
                // Sin conexión se muestra la caché; solo se avisa si la sesión expiró
                if case APIError.sesionExpirada = error { self.mostrarErrorAPI(error) }
                return
            }
            self.cargarSolicitudes()
        }
    }

    private func cargarSolicitudes() {
        guard let usuario = Sesion.usuarioActual else {
            solicitudes = []
            vistaAvatar.alpha = 0
            lblVacioTitulo.text = "Inicia sesión"
            lblVacioMensaje.text = "Ingresa a tu cuenta para enviar y revisar tus solicitudes de adopción."
            btnVacio.setTitle("Ingresar", for: .normal)
            actualizarVista()
            return
        }

        vistaAvatar.alpha = 1
        lblIniciales.text = usuario.iniciales

        let request: NSFetchRequest<SolicitudEntity> = SolicitudEntity.fetchRequest()
        request.predicate = NSPredicate(format: "usuario == %@", usuario)
        request.sortDescriptors = [NSSortDescriptor(key: "fecha", ascending: false)]
        do {
            solicitudes = try Sesion.contexto.fetch(request)
        } catch {
            print("Error al cargar solicitudes: \(error.localizedDescription)")
        }
        lblVacioTitulo.text = "Aún no tienes solicitudes"
        lblVacioMensaje.text = "Explora las mascotas disponibles y encuentra a tu nuevo compañero."
        btnVacio.setTitle("Explorar mascotas", for: .normal)
        actualizarVista()
    }

    private func actualizarVista() {
        let vacio = solicitudes.isEmpty
        tableView.backgroundView = vacio ? vistaVacia : nil
        tableView.reloadData()
    }

    @IBAction func btnEstadoVacio(_ sender: UIButton) {
        if Sesion.haySesion {
            tabBarController?.selectedIndex = 0
        } else {
            Navegacion.presentarLogin(desde: self)
        }
    }

    // MARK: - UITableViewDataSource

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        solicitudes.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "SolicitudCell", for: indexPath) as! SolicitudTableViewCell
        cell.configurar(con: solicitudes[indexPath.row])
        return cell
    }

    // MARK: - UITableViewDelegate

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        performSegue(withIdentifier: "mostrarDetalleSolicitud", sender: solicitudes[indexPath.row])
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "mostrarDetalleSolicitud",
           let destino = segue.destination as? DetalleSolicitudViewController,
           let solicitud = sender as? SolicitudEntity {
            destino.solicitud = solicitud
        }
    }
}

// MARK: - Celda prototipo

class SolicitudTableViewCell: UITableViewCell {

    @IBOutlet weak var imgPrincipal: UIImageView!
    @IBOutlet weak var lblTitulo: UILabel!
    @IBOutlet weak var lblDetalle: UILabel!
    @IBOutlet weak var lblEstado: UILabel?
    @IBOutlet weak var vistaEstado: UIView?

    func configurar(con solicitud: SolicitudEntity) {
        imgPrincipal.image = solicitud.mascota.imagenMascota
        lblTitulo.text = solicitud.mascota.nombre
        lblDetalle.text = solicitud.numero > 0 ? "Solicitud #\(solicitud.numero)\n\(solicitud.fechaCorta)" : "Enviada el \(solicitud.fechaCorta)"
        let colores = solicitud.coloresInsignia
        lblEstado?.text = solicitud.textoInsignia
        lblEstado?.textColor = colores.texto
        vistaEstado?.backgroundColor = colores.fondo
    }
}
