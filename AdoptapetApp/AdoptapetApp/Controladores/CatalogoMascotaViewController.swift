import UIKit
import CoreData

class CatalogoMascotaViewController: UIViewController, UICollectionViewDelegate, UICollectionViewDataSource,
                                     UICollectionViewDelegateFlowLayout, UITextFieldDelegate {

    @IBOutlet weak var collectionView: UICollectionView!
    @IBOutlet weak var txtBuscar: UITextField!
    @IBOutlet weak var btnIngresar: UIButton!
    @IBOutlet weak var btnFiltros: UIButton!
    @IBOutlet weak var scCategoria: UISegmentedControl!
    // Fuerte: vive en la barra de la escena y solo entra a la jerarquía como fondo de la colección.
    @IBOutlet var vistaSinResultados: UIView!
    @IBOutlet weak var lblVacioTitulo: UILabel!
    @IBOutlet weak var lblVacioMensaje: UILabel!
    @IBOutlet weak var btnVacio: UIButton!

    private var mascotas: [MascotaEntity] = []
    private var mascotasFiltradas: [MascotaEntity] = []
    private var filtroSexo: String?        // nil, "Hembra" o "Macho"
    private var avisoSinConexionMostrado = false
    /// Hasta que el backend responda (o falle) no se dice "no hay mascotas": la caché puede estar vacía la primera vez.
    private var catalogoConsultado = false

    private var contexto: NSManagedObjectContext {
        Sesion.contexto
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        collectionView.delegate = self
        collectionView.dataSource = self
        txtBuscar.delegate = self
        btnFiltros.showsMenuAsPrimaryAction = true
        scCategoria.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        actualizarMenuFiltros()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        btnIngresar.isHidden = Sesion.haySesion
        cargarMascotas()
        sincronizarMascotas()
    }

    // MARK: - Datos

    // Muestra lo que hay en Core Data (caché): el catálogo se ve al instante, incluso sin internet.
    private func cargarMascotas() {
        let request: NSFetchRequest<MascotaEntity> = MascotaEntity.fetchRequest()
        // Solo mascotas del backend (idRemoto > 0) que siguen disponibles
        request.predicate = NSPredicate(format: "idRemoto > 0 AND estado == %@", "Disponible")
        request.sortDescriptors = [NSSortDescriptor(key: "fechaRegistro", ascending: true)]

        do {
            mascotas = try contexto.fetch(request)
            aplicarFiltros()
        } catch {
            print("Error al cargar mascotas: \(error.localizedDescription)")
        }
    }

    // Pide el catálogo al backend (GET /api/pets), actualiza Core Data y descarga las fotos que faltan.
    private func sincronizarMascotas() {
        MascotasAPIService.shared.listarDisponibles { [weak self] resultado in
            guard let self else { return }
            self.catalogoConsultado = true
            switch resultado {
            case .success(let lista):
                // Las que salieron del catálogo pero tienen solicitud: se pide su estado real (En proceso, Adoptado...)
                for mascota in MascotaEntity.sincronizar(lista) {
                    MascotasAPIService.shared.obtener(id: mascota.idRemoto) { resultado in
                        if case .success(let api) = resultado {
                            mascota.actualizar(desde: api)
                            Sesion.guardarContexto()
                        }
                    }
                }
                self.cargarMascotas()
                MascotasAPIService.shared.descargarFotos(de: self.mascotas) { [weak self] mascota in
                    guard let self, let fila = self.mascotasFiltradas.firstIndex(of: mascota) else { return }
                    self.collectionView.reloadItems(at: [IndexPath(item: fila, section: 0)])
                }
            case .failure(let error):
                // Sin conexión se sigue mostrando la caché; el aviso aparece una sola vez
                self.aplicarFiltros()
                if !self.avisoSinConexionMostrado {
                    self.avisoSinConexionMostrado = true
                    self.mostrarErrorAPI(error, titulo: "No se pudo actualizar el catálogo")
                }
            }
        }
    }

    private func aplicarFiltros() {
        let texto = (txtBuscar.text ?? "").trimmingCharacters(in: .whitespaces).lowercased()
        let categoria = ["Todos", "Perro", "Gato"][scCategoria.selectedSegmentIndex]

        mascotasFiltradas = mascotas.filter { mascota in
            let coincideCategoria = categoria == "Todos" || mascota.especie == categoria
            let coincideSexo = filtroSexo == nil || mascota.sexo == filtroSexo
            let coincideTexto = texto.isEmpty || mascota.nombre.lowercased().contains(texto)
            return coincideCategoria && coincideSexo && coincideTexto
        }
        actualizarVistaVacia()
        collectionView.reloadData()
    }

    /// Fondo de la colección cuando no hay nada que mostrar:
    /// sin mascotas en el albergue, o sin coincidencias con la búsqueda y los filtros.
    private func actualizarVistaVacia() {
        guard mascotasFiltradas.isEmpty, !mascotas.isEmpty || catalogoConsultado else {
            collectionView.backgroundView = nil
            return
        }
        if mascotas.isEmpty {
            lblVacioTitulo.text = "Aún no hay mascotas"
            lblVacioMensaje.text = "Pronto publicaremos nuevas mascotas que buscan un hogar."
            btnVacio.isHidden = true
        } else {
            lblVacioTitulo.text = "Sin resultados"
            lblVacioMensaje.text = "No encontramos mascotas con esta búsqueda y especie."
            btnVacio.isHidden = false
        }
        collectionView.backgroundView = vistaSinResultados
    }

    private func actualizarMenuFiltros() {
        let sexo = UIMenu(title: "Sexo", options: .displayInline, children: [nil, "Hembra", "Macho"].map { valor in
            UIAction(title: valor ?? "Cualquiera", state: filtroSexo == valor ? .on : .off) { [weak self] _ in
                self?.filtroSexo = valor
                self?.actualizarMenuFiltros()
                self?.aplicarFiltros()
            }
        })
        btnFiltros.menu = UIMenu(title: "Filtrar mascotas", children: [sexo])
    }

    // MARK: - Acciones

    @IBAction func txtBuscarCambio(_ sender: UITextField) {
        aplicarFiltros()
    }

    @IBAction func scCategoriaCambio(_ sender: UISegmentedControl) {
        aplicarFiltros()
    }

    // Botón "Limpiar búsqueda y especie" del estado "Sin resultados".
    @IBAction func btnLimpiarBusqueda(_ sender: UIButton) {
        view.endEditing(true)
        txtBuscar.text = ""
        scCategoria.selectedSegmentIndex = 0
        filtroSexo = nil
        actualizarMenuFiltros()
        aplicarFiltros()
    }

    @IBAction func btnIngresar(_ sender: UIButton) {
        Navegacion.presentarLogin(desde: self)
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }

    // MARK: - UICollectionViewDataSource

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        mascotasFiltradas.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "MascotaCell", for: indexPath) as! MascotaCollectionViewCell
        cell.configurar(con: mascotasFiltradas[indexPath.item])
        return cell
    }

    // MARK: - UICollectionViewDelegateFlowLayout (2 columnas)

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let ancho = (collectionView.bounds.width - 24 * 2 - 16) / 2
        return CGSize(width: ancho, height: ancho * 0.75 + 102)
    }

    // MARK: - UICollectionViewDelegate

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let mascota = mascotasFiltradas[indexPath.item]
        performSegue(withIdentifier: "mostrarDetalleMascota", sender: mascota)
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "mostrarDetalleMascota",
           let destino = segue.destination as? DetalleMascotaViewController,
           let mascota = sender as? MascotaEntity {
            destino.mascota = mascota
        }
    }
}

// MARK: - Celda prototipo (diseñada en el Storyboard)

class MascotaCollectionViewCell: UICollectionViewCell {

    @IBOutlet weak var imgMascota: UIImageView!
    @IBOutlet weak var lblNombre: UILabel!
    @IBOutlet weak var lblResumen: UILabel!
    @IBOutlet weak var lblEstado: UILabel!
    @IBOutlet weak var vistaEstado: UIView!

    func configurar(con mascota: MascotaEntity) {
        imgMascota.image = mascota.imagenMascota
        lblNombre.text = mascota.nombre
        lblResumen.text = mascota.resumen
        let colores = colorParaEstado(mascota.estado)
        lblEstado.text = mascota.estado
        lblEstado.textColor = colores.texto
        vistaEstado.backgroundColor = colores.fondo
    }

    // Colores (texto, fondo) de la insignia según el estado de la mascota.
    private func colorParaEstado(_ estado: String) -> (texto: UIColor, fondo: UIColor) {
        switch estado {
        case "En proceso":
            return (UIColor(red: 0.70, green: 0.33, blue: 0.10, alpha: 1), UIColor(red: 1.00, green: 0.91, blue: 0.86, alpha: 1))
        case "Adoptado":
            return (UIColor(red: 0.36, green: 0.12, blue: 0.84, alpha: 1), UIColor(red: 0.93, green: 0.90, blue: 0.99, alpha: 1))
        default:
            return (UIColor(red: 0.12, green: 0.56, blue: 0.24, alpha: 1), UIColor(red: 0.86, green: 0.97, blue: 0.86, alpha: 1))
        }
    }
}
