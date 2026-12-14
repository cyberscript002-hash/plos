import ReplayKit
import Vision
import CoreImage
import CoreVideo

// Extensao de broadcast: recebe os frames da tela inteira do iPhone
// enquanto o usuario mantem a "Transmissao de Tela" ativa.
// ~1x por segundo, procura um QR Code na tela (framework Vision,
// o mesmo da camera do iPhone — funciona com emblema no meio)
// e envia o conteudo para o servidor no mesmo formato JSON
// da extensao do Chrome:
// { detected, qrCode, pageUrl, timestamp }
class SampleHandler: RPBroadcastSampleHandler {

    private let ciContext = CIContext()
    private let session: URLSession = {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 8
        return URLSession(configuration: cfg)
    }()

    private var frameCount = 0
    private var lastPost = Date.distantPast
    private var busy = false

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        // Transmissao iniciada pelo usuario na Central de Controle
    }

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer,
                                      with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video else { return }

        // O sistema entrega ~30-60 fps; processamos ~1 frame por segundo
        frameCount += 1
        guard frameCount % 30 == 0 else { return }
        guard !busy else { return }
        busy = true
        defer { busy = false }

        autoreleasepool {
            guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

            // Reduz a resolucao: mais rapido e dentro do limite de memoria da extensao
            let ci = CIImage(cvPixelBuffer: pixelBuffer)
            let maior = max(ci.extent.width, ci.extent.height)
            guard maior > 0 else { return }
            let escala = 720.0 / maior
            let reduzida = ci.transformed(by: CGAffineTransform(scaleX: escala, y: escala))
            guard let cgImage = ciContext.createCGImage(reduzida, from: reduzida.extent) else { return }

            let pedido = VNDetectBarcodesRequest { [weak self] request, _ in
                guard let self = self else { return }
                guard let observacoes = request.results as? [VNBarcodeObservation] else { return }
                for obs in observacoes where obs.symbology == .qr {
                    if let texto = obs.payloadStringValue, !texto.isEmpty {
                        self.post(qr: texto)
                        break
                    }
                }
            }
            pedido.symbologies = [.qr]

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            try? handler.perform([pedido])
        }
    }

    private func post(qr: String) {
        // No maximo 1 envio por segundo
        let agora = Date()
        guard agora.timeIntervalSince(lastPost) >= 1.0 else { return }
        lastPost = agora

        let corpo: [String: Any] = [
            "detected": true,
            "qrCode": qr,
            "pageUrl": "ios-app",
            "timestamp": Int64(agora.timeIntervalSince1970 * 1000)
        ]

        // Le a URL a cada envio: se voce mudar o link na tela do app,
        // o proximo envio ja usa o endereco novo
        guard let url = URL(string: Config.serverURL) else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: corpo)
        session.dataTask(with: req).resume()
    }

    override func broadcastFinished() {
        // Usuario parou a transmissao
    }
}
