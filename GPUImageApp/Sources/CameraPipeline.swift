import AVFoundation
import GPUImage
import Photos
import SwiftUI
import UIKit

final class CameraPipeline: NSObject, ObservableObject {
    @Published var status: String = "等待相机权限"
    @Published var currentFilterID: String = "passthrough"
    @Published var paramValue: Float = 1.0
    @Published var savedCount: Int = 0
    @Published var isCapturing: Bool = false
    @Published var toast: String?

    private var camera: Camera?
    private var renderView: RenderView?
    private var activeFilter: ImageProcessingOperation?
    private let pictureOutput = PictureOutput()
    private var location: PhysicalCameraLocation = .backFacing
    private var started = false
    private var captureTimeout: DispatchWorkItem?

    var currentItem: FilterItem {
        FilterCatalog.all.first { $0.id == currentFilterID } ?? FilterCatalog.all[0]
    }

    func start(renderView: RenderView) {
        self.renderView = renderView
        guard !started else {
            rebuildChain()
            return
        }
        started = true
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            setupCamera()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    if granted { self?.setupCamera() }
                    else { self?.status = "相机权限被拒绝，请在设置中开启" }
                }
            }
        default:
            status = "相机权限被拒绝，请在设置中开启"
        }
    }

    private func setupCamera() {
        do {
            let cam = try Camera(sessionPreset: .high, location: location, captureAsYUV: true)
            camera = cam
            rebuildChain()
            cam.startCapture()
            status = "GPUImage · Metal 实时渲染"
        } catch {
            status = "相机初始化失败：\(error.localizedDescription)"
        }
    }

    private func rebuildChain() {
        guard let cam = camera, let view = renderView else { return }
        cam.removeAllTargets()
        activeFilter?.removeAllTargets()
        pictureOutput.imageAvailableCallback = nil
        pictureOutput.onlyCaptureNextFrame = true

        let item = currentItem
        let filter = item.make()
        activeFilter = filter
        let initialParam = item.paramDefault
        paramValue = initialParam
        item.applyParam?(filter, initialParam)

        cam --> filter --> view
        filter --> pictureOutput
    }

    func selectFilter(_ item: FilterItem) {
        currentFilterID = item.id
        guard started, camera != nil else { return }
        rebuildChain()
    }

    func updateParam(_ value: Float) {
        paramValue = value
        if let filter = activeFilter {
            currentItem.applyParam?(filter, value)
        }
    }

    func flipCamera() {
        location = (location == .backFacing) ? .frontFacing : .backFacing
        camera?.stopCapture()
        camera = nil
        setupCamera()
    }

    func capture() {
        guard !isCapturing, camera != nil else { return }
        isCapturing = true
        showToast("正在抓帧...")
        pictureOutput.onlyCaptureNextFrame = true
        pictureOutput.imageAvailableCallback = { [weak self] image in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.captureTimeout?.cancel()
                self.isCapturing = false
                self.saveToPhotos(image)
            }
        }
        let timeout = DispatchWorkItem { [weak self] in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.pictureOutput.imageAvailableCallback = nil
                self.isCapturing = false
                self.showToast("抓帧超时，请重试")
            }
        }
        captureTimeout = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0, execute: timeout)
    }

    private func saveToPhotos(_ image: UIImage) {
        guard PHPhotoLibrary.authorizationStatus(for: .addOnly) == .authorized else {
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { [weak self] status in
                DispatchQueue.main.async {
                    if status == .authorized { self?.saveToPhotos(image) }
                    else { self?.showToast("相册权限被拒绝") }
                }
            }
            return
        }
        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.creationRequestForAsset(from: image)
        }) { [weak self] success, error in
            DispatchQueue.main.async {
                if success {
                    self?.savedCount += 1
                    self?.showToast("已保存到相册")
                } else {
                    self?.showToast("保存失败：\(error?.localizedDescription ?? "未知错误")")
                }
            }
        }
    }

    private func showToast(_ message: String) {
        toast = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [weak self] in
            if self?.toast == message { self?.toast = nil }
        }
    }
}
