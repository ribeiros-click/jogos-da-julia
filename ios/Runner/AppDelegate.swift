import AVFoundation
import Flutter
import StoreKit
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let r = engineBridge.pluginRegistry.registrar(forPlugin: "NotasPiano") {
      NotasPiano.register(with: r)
    }
    if let r = engineBridge.pluginRegistry.registrar(forPlugin: "VozDoApp") {
      VozDoApp.register(with: r)
    }
    if let r = engineBridge.pluginRegistry.registrar(forPlugin: "LojaDoApp") {
      LojaDoApp.register(with: r)
    }
  }
}

/// Som do Pianinho Mágico: as notas ficam na memória e saem na hora do toque.
/// O lado Dart está em lib/games/piano/motor_nativo.dart.
class NotasPiano: NSObject, FlutterPlugin {
  private let registrar: FlutterPluginRegistrar
  private var motor: AVAudioEngine?
  private var vozes: [AVAudioPlayerNode] = []  // várias, para as notas soarem juntas
  private var notas: [AVAudioPCMBuffer] = []
  private var proxima = 0

  init(_ registrar: FlutterPluginRegistrar) { self.registrar = registrar }

  static func register(with registrar: FlutterPluginRegistrar) {
    let canal = FlutterMethodChannel(name: "jogosdajulia/notas", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(NotasPiano(registrar), channel: canal)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    do {
      switch call.method {
      case "carregar": try carregar(call.arguments as? [String] ?? [])
      case "tocar": try tocar(call.arguments as? Int ?? 0)
      case "fechar": fechar()
      default: return result(FlutterMethodNotImplemented)
      }
      result(nil)
    } catch {
      result(FlutterError(code: "som", message: error.localizedDescription, details: nil))
    }
  }

  private func carregar(_ arquivos: [String]) throws {
    fechar()
    for a in arquivos {
      guard let url = Bundle.main.url(forResource: registrar.lookupKey(forAsset: a), withExtension: nil) else {
        throw CocoaError(.fileNoSuchFile)
      }
      let f = try AVAudioFile(forReading: url)
      guard let b = AVAudioPCMBuffer(pcmFormat: f.processingFormat, frameCapacity: AVAudioFrameCount(f.length)) else {
        throw CocoaError(.fileReadCorruptFile)
      }
      try f.read(into: b)
      notas.append(b)
    }
    guard let formato = notas.first?.format else { return }
    let m = AVAudioEngine()
    vozes = (0..<8).map { _ in AVAudioPlayerNode() }
    for v in vozes {
      m.attach(v)
      m.connect(v, to: m.mainMixerNode, format: formato)
    }
    m.mainMixerNode.outputVolume = 0.7  // folga para várias notas juntas
    motor = m
    try ligar()
  }

  private func ligar() throws {
    guard let m = motor else { return }
    m.stop()
    let sessao = AVAudioSession.sharedInstance()
    try? sessao.setPreferredIOBufferDuration(0.005)  // blocos curtos: menos espera
    try sessao.setActive(true)
    m.prepare()
    try m.start()
    vozes.forEach { $0.play() }  // já em marcha, a nota entra no próximo bloco
  }

  /// Ligação, fone tirado ou o fim de outro som do app podem parar o motor.
  private var parado: Bool {
    guard let m = motor, m.isRunning, let t = m.outputNode.lastRenderTime, t.isHostTimeValid else { return true }
    return AVAudioTime.seconds(forHostTime: mach_absolute_time()) - AVAudioTime.seconds(forHostTime: t.hostTime) > 0.2
  }

  private func tocar(_ n: Int) throws {
    guard motor != nil, notas.indices.contains(n) else { return }
    if parado { try ligar() }
    let v = vozes[proxima]
    proxima = (proxima + 1) % vozes.count
    v.scheduleBuffer(notas[n], at: nil, options: .interrupts)
  }

  private func fechar() {
    motor?.stop()
    motor = nil
    vozes = []
    notas = []
  }
}

/// Lê as instruções com a voz do próprio aparelho.
/// O lado Dart está em lib/voz_nativa.dart.
class VozDoApp: NSObject, FlutterPlugin {
  private let leitor = AVSpeechSynthesizer()

  static func register(with registrar: FlutterPluginRegistrar) {
    let canal = FlutterMethodChannel(name: "jogosdajulia/voz", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(VozDoApp(), channel: canal)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let a = call.arguments as? [String: String] ?? [:]
    switch call.method {
    case "tem": return result(AVSpeechSynthesisVoice(language: a["lingua"]) != nil)
    case "falar":
      leitor.stopSpeaking(at: .immediate)
      let fala = AVSpeechUtterance(string: a["texto"] ?? "")
      fala.voice = AVSpeechSynthesisVoice(language: a["lingua"])
      fala.rate = AVSpeechUtteranceDefaultSpeechRate * 0.9  // um pouco mais devagar, para criança
      leitor.speak(fala)
    case "parar": leitor.stopSpeaking(at: .immediate)
    default: return result(FlutterMethodNotImplemented)
    }
    result(nil)
  }
}

/// Mostra a janela de estrelas da própria Apple.
/// O lado Dart está em lib/loja.dart.
class LojaDoApp: NSObject, FlutterPlugin {
  static func register(with registrar: FlutterPluginRegistrar) {
    let canal = FlutterMethodChannel(name: "jogosdajulia/loja", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(LojaDoApp(), channel: canal)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "avaliar" else { return result(FlutterMethodNotImplemented) }
    let cenas = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    if let cena = cenas.first(where: { $0.activationState == .foregroundActive }) {
      if #available(iOS 16.0, *) {
        Task { @MainActor in AppStore.requestReview(in: cena) }
      } else {
        SKStoreReviewController.requestReview(in: cena)
      }
    }
    result(nil)
  }
}
