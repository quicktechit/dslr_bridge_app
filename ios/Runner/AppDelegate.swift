import Flutter
import ImageCaptureCore
import UIKit

// Used with the Flutter template that adopts the UIScene lifecycle
// (FlutterImplicitEngineDelegate).
@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
    private var cameraBridge: CameraBridge?

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
        GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
        let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "CameraBridge")
        if let messenger = registrar?.messenger() {
            cameraBridge = CameraBridge(messenger: messenger)
        }
    }
}

// MARK: - CameraBridge (ImageCaptureCore)
//
// Implements the same method channel the Android USB handler uses, but with
// Apple's high-level ImageCaptureCore API (iOS 13+):
//   listDevices, connect, listFiles, thumbnail, download, disconnect
//
// NOTE: written against the documented ImageCaptureCore API but not compiled
// in CI. Test on a real device with a camera on the Lightning/USB-C port.

final class CameraBridge: NSObject {
    private let channel: FlutterMethodChannel
    private let browser = ICDeviceBrowser()
    private var devices: [String: ICCameraDevice] = [:]
    private var camera: ICCameraDevice?
    private var files: [String: ICCameraFile] = [:]
    private var openResult: FlutterResult?
    private var thumbnailWaiters: [String: [FlutterResult]] = [:]

    init(messenger: FlutterBinaryMessenger) {
        channel = FlutterMethodChannel(name: "com.dslrbridge/usb_ptp", binaryMessenger: messenger)
        super.init()
        browser.delegate = self
        channel.setMethodCallHandler { [weak self] call, result in
            self?.handle(call, result)
        }
    }

    private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        let args = call.arguments as? [String: Any]
        switch call.method {
        case "listDevices":
            browser.browsedDeviceTypeMask = ICDeviceTypeMask(
                rawValue: ICDeviceTypeMask.camera.rawValue | ICDeviceLocationTypeMask.local.rawValue
            )!
            browser.start()
            // Give ImageCaptureCore a moment to report attached cameras.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                guard let self = self else { return }
                result(self.devices.map { ["id": $0.key, "name": $0.value.name ?? $0.key] })
            }

        case "connect":
            guard let id = args?["deviceId"] as? String, let device = devices[id] else {
                result(FlutterError(code: "NO_DEVICE", message: "Camera not found.", details: nil))
                return
            }
            camera = device
            files = [:]
            openResult = result
            device.delegate = self
            device.requestOpenSession()

        case "listFiles":
            guard let camera = camera else {
                result(FlutterError(code: "NOT_CONNECTED", message: "No camera session.", details: nil))
                return
            }
            files = [:]
            var out: [[String: Any]] = []
            for case let file as ICCameraFile in (camera.mediaFiles ?? []) {
                let id = identifier(for: file)
                files[id] = file
                var entry: [String: Any] = [
                    "id": id,
                    "name": file.name ?? id,
                    "size": Int(file.fileSize),
                ]
                if let date = file.creationDate {
                    entry["dateMillis"] = Int(date.timeIntervalSince1970 * 1000)
                }
                out.append(entry)
            }
            result(out)

        case "thumbnail":
            guard let id = args?["id"] as? String, let file = files[id] else {
                result(nil)
                return
            }
            if let image = file.thumbnailIfAvailable {
                result(jpegData(from: image))
            } else {
                thumbnailWaiters[id, default: []].append(result)
                file.requestThumbnail()
            }

        case "download":
            guard let id = args?["id"] as? String,
                  let destPath = args?["destPath"] as? String,
                  let file = files[id] else {
                result(FlutterError(code: "NOT_FOUND", message: "File not found.", details: nil))
                return
            }
            let destination = URL(fileURLWithPath: destPath)
            let options: [ICDownloadOption: Any] = [
                .downloadsDirectoryURL: destination.deletingLastPathComponent(),
                .saveAsFilename: destination.lastPathComponent,
                .overwrite: true,
            ]
            file.requestDownload(options: options) { _, error in
                if let error = error {
                    result(FlutterError(code: "DOWNLOAD_FAILED", message: error.localizedDescription, details: nil))
                } else {
                    result(nil)
                }
            }

        case "disconnect":
            camera?.requestCloseSession()
            camera = nil
            files = [:]
            result(nil)

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func identifier(for file: ICCameraFile) -> String {
        let stamp = Int((file.creationDate?.timeIntervalSince1970 ?? 0) * 1000)
        return "\(file.name ?? "file")|\(file.fileSize)|\(stamp)"
    }

    private func jpegData(from image: CGImage) -> FlutterStandardTypedData? {
        guard let data = UIImage(cgImage: image).jpegData(compressionQuality: 0.8) else { return nil }
        return FlutterStandardTypedData(bytes: data)
    }
}

extension CameraBridge: ICDeviceBrowserDelegate {
    func deviceBrowser(_ browser: ICDeviceBrowser, didAdd device: ICDevice, moreComing: Bool) {
        if let cameraDevice = device as? ICCameraDevice {
            devices[cameraDevice.uuidString ?? cameraDevice.name ?? UUID().uuidString] = cameraDevice
        }
    }

    func deviceBrowser(_ browser: ICDeviceBrowser, didRemove device: ICDevice, moreGoing: Bool) {
        devices = devices.filter { $0.value !== device }
    }
}

extension CameraBridge: ICCameraDeviceDelegate {
    func didRemove(_ device: ICDevice) {
        devices = devices.filter { $0.value !== device }
        if camera === device { camera = nil }
    }

    func device(_ device: ICDevice, didOpenSessionWithError error: Error?) {
        if let error = error {
            openResult?(FlutterError(code: "OPEN_FAILED", message: error.localizedDescription, details: nil))
            openResult = nil
            camera = nil
        }
        // Success is reported once the content catalog is ready.
    }

    func device(_ device: ICDevice, didCloseSessionWithError error: Error?) {}

    func deviceDidBecomeReady(withCompleteContentCatalog device: ICCameraDevice) {
        openResult?(nil)
        openResult = nil
    }

    func cameraDevice(_ camera: ICCameraDevice, didAdd items: [ICCameraItem]) {}

    func cameraDevice(_ camera: ICCameraDevice, didRemove items: [ICCameraItem]) {}

    func cameraDevice(_ camera: ICCameraDevice, didReceiveThumbnail thumbnail: CGImage?, for item: ICCameraItem, error: Error?) {
        guard let file = item as? ICCameraFile else { return }
        let id = identifier(for: file)
        let waiters = thumbnailWaiters.removeValue(forKey: id) ?? []
        let data: FlutterStandardTypedData? = thumbnail.flatMap { jpegData(from: $0) }
        waiters.forEach { $0(data) }
    }

    func cameraDevice(_ camera: ICCameraDevice, didReceiveMetadataFor item: ICCameraItem, error: Error?) {}

    func cameraDevice(_ camera: ICCameraDevice, didReceivePTPEvent eventData: Data) {}

    func cameraDeviceDidChangeCapability(_ camera: ICCameraDevice) {}

    func cameraDeviceDidRemoveAccessRestriction(_ device: ICDevice) {}

    func cameraDeviceDidEnableAccessRestriction(_ device: ICDevice) {}
}

