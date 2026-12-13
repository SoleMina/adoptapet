import Foundation
import CoreData

// Core Data funciona como caché del backend: las pantallas siguen leyendo entidades,
// y estas funciones las crean o actualizan con lo que devuelve el API (se buscan por idRemoto).

// MARK: - Usuario

extension UsuarioEntity {

    // Crea o actualiza el usuario local con los datos del backend.
    @discardableResult
    static func guardar(desde api: UsuarioAPI) -> UsuarioEntity {
        let request: NSFetchRequest<UsuarioEntity> = UsuarioEntity.fetchRequest()
        request.predicate = NSPredicate(format: "idRemoto == %lld OR usuario ==[c] %@", api.id, api.username)
        request.fetchLimit = 1
        let usuario = (try? Sesion.contexto.fetch(request).first) ?? {
            let nuevo = UsuarioEntity(context: Sesion.contexto)
            nuevo.id = UUID()
            nuevo.contrasena = ""
            return nuevo
        }()
        usuario.actualizar(desde: api)
        Sesion.guardarContexto()
        return usuario
    }

    func actualizar(desde api: UsuarioAPI) {
        idRemoto = api.id
        usuario = api.username
        correo = api.email
        nombres = api.firstName ?? ""
        apellidos = api.lastName ?? ""
        documentoTipo = DocumentoIdentidad.desde(api.documentType).rawValue
        dni = api.dni
        fechaNacimiento = APIService.fecha(api.birthDate)
        telefono = api.phone
        direccion = api.address
    }
}

// MARK: - Mascota

extension MascotaEntity {

    static func buscar(idRemoto: Int64) -> MascotaEntity? {
        let request: NSFetchRequest<MascotaEntity> = MascotaEntity.fetchRequest()
        request.predicate = NSPredicate(format: "idRemoto == %lld", idRemoto)
        request.fetchLimit = 1
        return try? Sesion.contexto.fetch(request).first
    }

    // Deja en Core Data el catálogo del backend. Se borran las mascotas que ya no están disponibles,
    // Esas se marcan como no disponibles y se devuelven, para pedir su estado real con /api/pets/{id}.
    @discardableResult
    static func sincronizar(_ lista: [MascotaAPI]) -> [MascotaEntity] {
        var vigentes = Set<Int64>()
        for api in lista {
            let mascota = buscar(idRemoto: api.id) ?? nueva(idRemoto: api.id)
            mascota.actualizar(desde: api)
            vigentes.insert(api.id)
        }
        var desactualizadas: [MascotaEntity] = []
        let request: NSFetchRequest<MascotaEntity> = MascotaEntity.fetchRequest()
        for mascota in (try? Sesion.contexto.fetch(request)) ?? [] where !vigentes.contains(mascota.idRemoto) {
            if (mascota.solicitudes?.count ?? 0) == 0 {
                Sesion.contexto.delete(mascota)
            } else if mascota.estado == "Disponible" {
                // Ya no sale en el catálogo (reservada o adoptada): que no se siga mostrando como disponible
                mascota.estado = "No disponible"
                desactualizadas.append(mascota)
            }
        }
        Sesion.guardarContexto()
        return desactualizadas
    }

    static func nueva(idRemoto: Int64) -> MascotaEntity {
        let mascota = MascotaEntity(context: Sesion.contexto)
        mascota.id = UUID()
        mascota.idRemoto = idRemoto
        mascota.nombre = ""
        mascota.especie = ""
        mascota.sexo = ""
        mascota.edad = ""
        mascota.tamano = ""
        mascota.descripcion = ""
        mascota.salud = ""
        mascota.estado = "Disponible"
        mascota.fechaRegistro = Date()
        return mascota
    }

    func actualizar(desde api: MascotaAPI) {
        idRemoto = api.id
        nombre = api.name
        especie = api.species
        raza = api.breed
        sexo = api.sex == "FEMALE" ? "Hembra" : "Macho"
        edad = MascotaEntity.textoEdad(anios: api.ageYears ?? 0, meses: api.ageMonths ?? 0)
        descripcion = api.observations ?? ""
        salud = MascotaEntity.textoSalud(api.healthStatus)
        estado = MascotaEntity.textoEstado(api.adoptionStatus)
        fechaRegistro = APIService.fecha(api.createdAt) ?? fechaRegistro
        
        if imagenURL != api.imageUrl {
            imagenURL = api.imageUrl
            fotoData = nil
        }
    }

    static func textoEdad(anios: Int, meses: Int) -> String {
        if anios > 0 { return anios == 1 ? "1 año" : "\(anios) años" }
        if meses > 0 { return meses == 1 ? "1 mes" : "\(meses) meses" }
        return "Menos de 1 mes"
    }

    static func textoSalud(_ estado: String) -> String {
        switch estado {
        case "HEALTHY": return "Saludable"
        case "IN_TREATMENT": return "En tratamiento"
        default: return "No apta por ahora"
        }
    }

    static func textoEstado(_ estado: String) -> String {
        switch estado {
        case "AVAILABLE": return "Disponible"
        case "RESERVED": return "En proceso"
        case "ADOPTED": return "Adoptado"
        default: return "No disponible"
        }
    }
}

// MARK: - Solicitud

extension SolicitudEntity {

    // Deja en Core Data las solicitudes del adoptante tal como están en el backend.
    // Devuelve las mascotas que no estaban en el teléfono, para completarlas con /api/pets/{id}.
    @discardableResult
    static func sincronizar(_ lista: [SolicitudAPI], usuario: UsuarioEntity) -> [MascotaEntity] {
        var vigentes = Set<Int64>()
        var mascotasIncompletas: [MascotaEntity] = []
        for api in lista {
            let request: NSFetchRequest<SolicitudEntity> = SolicitudEntity.fetchRequest()
            request.predicate = NSPredicate(format: "idRemoto == %lld", api.id)
            request.fetchLimit = 1
            let solicitud = (try? Sesion.contexto.fetch(request).first) ?? nueva(para: usuario)
            // value(forKey:) porque en una solicitud nueva la relación todavía está vacía
            let actual = solicitud.value(forKey: "mascota") as? MascotaEntity
            if actual == nil || actual?.idRemoto != api.petId {
                if let mascota = MascotaEntity.buscar(idRemoto: api.petId) {
                    solicitud.mascota = mascota
                } else {
                    
                    let mascota = MascotaEntity.nueva(idRemoto: api.petId)
                    mascota.nombre = api.petName
                    mascota.especie = api.petSpecies ?? ""
                    solicitud.mascota = mascota
                    mascotasIncompletas.append(mascota)
                }
            }
            solicitud.actualizar(desde: api)
            vigentes.insert(api.id)
        }
        let request: NSFetchRequest<SolicitudEntity> = SolicitudEntity.fetchRequest()
        request.predicate = NSPredicate(format: "usuario == %@", usuario)
        for solicitud in (try? Sesion.contexto.fetch(request)) ?? [] where !vigentes.contains(solicitud.idRemoto) {
            Sesion.contexto.delete(solicitud)
        }
        Sesion.guardarContexto()
        return mascotasIncompletas
    }

    private static func nueva(para usuario: UsuarioEntity) -> SolicitudEntity {
        let solicitud = SolicitudEntity(context: Sesion.contexto)
        solicitud.id = UUID()
        solicitud.fecha = Date()
        solicitud.estado = "En revisión"
        solicitud.usuario = usuario
        // Los datos personales viven en el perfil del backend
        solicitud.nombres = usuario.nombres
        solicitud.apellidos = usuario.apellidos
        solicitud.correo = usuario.correo
        solicitud.dni = usuario.dni
        solicitud.fechaNacimiento = usuario.fechaNacimiento
        solicitud.telefono = usuario.telefono
        solicitud.direccion = usuario.direccion
        return solicitud
    }

    func actualizar(desde api: SolicitudAPI) {
        idRemoto = api.id
        numero = Int32(clamping: api.id)
        estado = SolicitudEntity.textoEstado(api.status)
        fecha = APIService.fecha(api.createdAt) ?? fecha
        motivo = api.adoptionReason ?? motivo
        tipoVivienda = api.housingType ?? tipoVivienda
        if let personas = api.householdSize { personasHogar = Int16(clamping: personas) }
        if let otras = api.otherPets { otrasMascotas = otras.lowercased().hasPrefix("s") }
        motivoCancelacion = api.cancellationReason
    }

    static func textoEstado(_ estado: String) -> String {
        switch estado {
        case "APPROVED": return "Aprobada"
        case "REJECTED": return "Rechazada"
        case "COMPLETED": return "Completada"
        case "CANCELLED": return "Cancelada"
        case "NO_SHOW": return "No asistió"
        default: return "En revisión"
        }
    }
}
