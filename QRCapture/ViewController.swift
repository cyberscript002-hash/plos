import UIKit

// Tela principal: campo para MUDAR O LINK DO SERVIDOR quando quiser,
// instrucoes de uso e teste de conexao.
// A captura em si e feita pela extensao de broadcast (ReplayKit),
// iniciada pela Central de Controle do iPhone.
class ViewController: UIViewController {

    private let statusLabel = UILabel()
    private let urlField = UITextField()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white

        let titulo = UILabel()
        titulo.text = "QR Capture"
        titulo.font = .boldSystemFont(ofSize: 28)

        let lblLink = UILabel()
        lblLink.text = "Link do servidor (pode mudar quando quiser):"
        lblLink.font = .systemFont(ofSize: 13)
        lblLink.textColor = .darkGray

        urlField.text = Config.serverURL
        urlField.borderStyle = .roundedRect
        urlField.keyboardType = .URL
        urlField.autocapitalizationType = .none
        urlField.autocorrectionType = .no
        urlField.font = .systemFont(ofSize: 14)

        let btnSalvar = UIButton(type: .system)
        btnSalvar.setTitle("SALVAR LINK", for: .normal)
        btnSalvar.titleLabel?.font = .boldSystemFont(ofSize: 15)
        btnSalvar.addTarget(self, action: #selector(salvarLink), for: .touchUpInside)

        let instrucoes = UITextView()
        instrucoes.isEditable = false
        instrucoes.font = .systemFont(ofSize: 15)
        instrucoes.text = """
        Como capturar o QR Code do jogo:

        1. Abra a Central de Controle do iPhone
           (arraste do canto superior direito).

        2. Segure o botao de GRAVAR TELA (o circulo
           com um ponto dentro).

        3. Escolha "QRCapture" na lista e toque em
           "Iniciar Transmissao".

        4. Volte para o jogo com o QR Code na tela.

        Pronto! Enquanto a transmissao estiver ativa,
        o app le a tela cerca de 1x por segundo; quando
        o QR aparecer, ele e decodificado e enviado
        automaticamente para o link salvo acima.

        Para parar: toque no indicador vermelho
        no topo da tela e confirme "Parar".
        """

        let botaoTeste = UIButton(type: .system)
        botaoTeste.setTitle("TESTAR CONEXÃO COM O SERVIDOR", for: .normal)
        botaoTeste.titleLabel?.font = .boldSystemFont(ofSize: 15)
        botaoTeste.addTarget(self, action: #selector(testarServidor), for: .touchUpInside)

        statusLabel.text = ""
        statusLabel.font = .systemFont(ofSize: 14)
        statusLabel.numberOfLines = 0
        statusLabel.textAlignment = .center

        let stack = UIStackView(arrangedSubviews: [
            titulo, lblLink, urlField, btnSalvar, instrucoes, botaoTeste, statusLabel
        ])
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20)
        ])
    }

    @objc private func salvarLink() {
        let texto = (urlField.text ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if texto.hasPrefix("http://") || texto.hasPrefix("https://") {
            Config.saveServerURL(texto)
            statusLabel.text = "✅ Link salvo! Os proximos QRs ja vao para o endereco novo."
            view.endEditing(true)
        } else {
            statusLabel.text = "❌ Link invalido. Precisa comecar com http:// ou https://"
        }
    }

    @objc private func testarServidor() {
        statusLabel.text = "Testando..."
        guard let url = URL(string: Config.serverURL) else { return }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.timeoutInterval = 10
        let body: [String: Any] = [
            "detected": false,
            "qrCode": NSNull(),
            "pageUrl": "ios-app-teste",
            "timestamp": Int64(Date().timeIntervalSince1970 * 1000)
        ]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)

        URLSession.shared.dataTask(with: req) { _, resp, err in
            DispatchQueue.main.async {
                if let err = err {
                    self.statusLabel.text = "❌ Falha: " + err.localizedDescription
                } else if let http = resp as? HTTPURLResponse {
                    self.statusLabel.text = "✅ Servidor respondeu! HTTP \(http.statusCode)"
                }
            }
        }.resume()
    }
}
