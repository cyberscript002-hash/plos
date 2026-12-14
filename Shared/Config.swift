import Foundation
import UIKit

// Configuracao compartilhada entre o app e a extensao de captura.
// A URL do servidor pode ser alterada NA TELA DO APP, a qualquer momento,
// sem precisar recompilar. O app grava num pasteboard nomeado que a
// extensao consegue ler (tecnica permitida entre app e sua extensao).
enum Config {

    // Link padrao (usado ate voce salvar outro na tela do app)
    static let defaultURL = "http://67.217.58.198/sites/12/recebe_qr.php"

    private static let pbName = UIPasteboard.Name("qrcapture.cfg.url")

    // URL atual: a salva pelo usuario, ou a padrao
    static var serverURL: String {
        if let pb = UIPasteboard(name: pbName, create: false),
           let url = pb.string,
           url.hasPrefix("http") {
            return url
        }
        return defaultURL
    }

    // Chamado pelo app quando o usuario salva um novo link
    static func saveServerURL(_ url: String) {
        let pb = UIPasteboard(name: pbName, create: true)
        pb?.string = url
    }
}
