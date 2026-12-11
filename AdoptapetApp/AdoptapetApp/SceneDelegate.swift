import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?


    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        // Use this method to optionally configure and attach the UIWindow `window` to the provided UIWindowScene `scene`.
        // If using a storyboard, the `window` property will automatically be initialized and attached to the scene.
        // This delegate does not imply the connecting scene or session are new (see `application:configurationForConnectingSceneSession` instead).
        guard let _ = (scene as? UIWindowScene) else { return }

        // Si ya hay una sesión guardada, se entra directo al catálogo.
        if Sesion.haySesion {
            window?.rootViewController = Navegacion.storyboard.instantiateViewController(withIdentifier: Navegacion.idPrincipal)
        }
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        // Called as the scene is being released by the system.
        // This occurs shortly after the scene enters the background, or when its session is discarded.
        // Release any resources associated with this scene that can be re-created the next time the scene connects.
        // The scene may re-connect later, as its session was not necessarily discarded (see `application:didDiscardSceneSessions` instead).
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        // Called when the scene has moved from an inactive state to an active state.
        // Use this method to restart any tasks that were paused (or not yet started) when the scene was inactive.
    }

    func sceneWillResignActive(_ scene: UIScene) {
        // Called when the scene will move from an active state to an inactive state.
        // This may occur due to temporary interruptions (ex. an incoming phone call).
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        // Called as the scene transitions from the background to the foreground.
        // Use this method to undo the changes made on entering the background.
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        // Called as the scene transitions from the foreground to the background.
        // Use this method to save data, release shared resources, and store enough scene-specific state information
        // to restore the scene back to its current state.

        // Save changes in the application's managed object context when the application transitions to the background.
        (UIApplication.shared.delegate as? AppDelegate)?.saveContext()
    }


}

// MARK: - Navegación entre flujos

enum Navegacion {

    static let storyboard = UIStoryboard(name: "Main", bundle: nil)

    static let idBienvenida = "BienvenidaNavigationController"
    static let idPrincipal = "MainTabBarController"
    static let idLogin = "LoginViewController"
    static let idRegistroUsuario = "RegistroUsuarioViewController"

    private static var window: UIWindow? {
        let escena = UIApplication.shared.connectedScenes.first as? UIWindowScene
        return (escena?.delegate as? SceneDelegate)?.window
    }

    /// Cambia la raíz de la app por el Tab Bar (Explorar, Solicitudes, Avisos, Perfil).
    static func mostrarPrincipal() {
        cambiarRaiz(storyboard.instantiateViewController(withIdentifier: idPrincipal))
    }

    /// Vuelve a la pantalla de bienvenida.
    static func mostrarBienvenida() {
        cambiarRaiz(storyboard.instantiateViewController(withIdentifier: idBienvenida))
    }

    /// Presenta el login de forma modal (desde el catálogo, detalle, perfil, etc.).
    static func presentarLogin(desde origen: UIViewController) {
        presentarModal(idLogin, desde: origen)
    }

    /// Presenta "Crea tu cuenta" de forma modal (desde el perfil).
    static func presentarRegistroUsuario(desde origen: UIViewController) {
        presentarModal(idRegistroUsuario, desde: origen)
    }

    private static func presentarModal(_ id: String, desde origen: UIViewController) {
        let pantalla = storyboard.instantiateViewController(withIdentifier: id)
        let navegacion = UINavigationController(rootViewController: pantalla)
        navegacion.setNavigationBarHidden(true, animated: false)
        navegacion.modalPresentationStyle = .fullScreen
        origen.present(navegacion, animated: true)
    }

    private static func cambiarRaiz(_ controlador: UIViewController) {
        guard let window else { return }
        window.rootViewController = controlador
        UIView.transition(with: window, duration: 0.35, options: .transitionCrossDissolve, animations: nil)
    }
}
