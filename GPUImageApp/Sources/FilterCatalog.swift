import Foundation
import GPUImage

struct FilterItem: Identifiable {
    let id: String
    let name: String
    let group: String
    let make: () -> ImageProcessingOperation
    let paramTitle: String?
    let paramRange: ClosedRange<Float>?
    let paramDefault: Float
    let applyParam: ((ImageProcessingOperation, Float) -> Void)?

    var hasParam: Bool { paramRange != nil }
}

enum FilterCatalog {
    static let groups = ["原图", "调色", "胶片", "风格", "特效", "艺术"]

    private static func item<T: ImageProcessingOperation>(
        _ id: String,
        _ name: String,
        _ group: String,
        _ make: @escaping () -> T,
        param: String? = nil,
        range: ClosedRange<Float>? = nil,
        def: Float = 0,
        _ apply: @escaping (T, Float) -> Void = { _, _ in }
    ) -> FilterItem {
        FilterItem(
            id: id,
            name: name,
            group: group,
            make: make,
            paramTitle: param,
            paramRange: range,
            paramDefault: def,
            applyParam: range == nil ? nil : { op, value in
                if let typed = op as? T { apply(typed, value) }
            }
        )
    }

    static let all: [FilterItem] = [
        item("passthrough", "原图", "原图", { BasicOperation(fragmentFunctionName: "passthroughFragment", numberOfInputs: 1) }),

        // 调色
        item("saturation", "饱和度", "调色", { SaturationAdjustment() },
             param: "饱和度", range: 0.0...2.5, def: 1.0) { $0.saturation = $1 },
        item("brightness", "亮度", "调色", { BrightnessAdjustment() },
             param: "亮度", range: -0.5...0.5, def: 0.0) { $0.brightness = $1 },
        item("contrast", "对比度", "调色", { ContrastAdjustment() },
             param: "对比度", range: 0.0...4.0, def: 1.2) { $0.contrast = $1 },
        item("exposure", "曝光", "调色", { ExposureAdjustment() },
             param: "曝光", range: -2.0...2.0, def: 0.0) { $0.exposure = $1 },
        item("gamma", "伽马", "调色", { GammaAdjustment() },
             param: "伽马", range: 0.2...3.0, def: 1.0) { $0.gamma = $1 },
        item("hue", "色相", "调色", { HueAdjustment() },
             param: "色相", range: 0.0...360.0, def: 90.0) { $0.hue = $1 },
        item("vibrance", "鲜艳度", "调色", { Vibrance() },
             param: "鲜艳度", range: -2.0...2.0, def: 0.5) { $0.vibrance = $1 },
        item("whitebalance", "白平衡", "调色", { WhiteBalance() },
             param: "色温", range: 2500.0...9000.0, def: 5000.0) { $0.temperature = $1 },
        item("sharpen", "锐化", "调色", { Sharpen() },
             param: "锐度", range: 0.0...2.0, def: 0.5) { $0.sharpness = $1 },
        item("levels", "色阶", "调色", { LevelsAdjustment() }),

        // 胶片
        item("amatorka", "Amatorka", "胶片", { AmatorkaFilter() },
             param: "强度", range: 0.0...1.0, def: 1.0) { $0.intensity = $1 },
        item("missetikate", "Miss Etikate", "胶片", { MissEtikateFilter() },
             param: "强度", range: 0.0...1.0, def: 1.0) { $0.intensity = $1 },
        item("softelegance", "Soft Elegance", "胶片", { SoftElegance() },
             param: "强度", range: 0.0...1.0, def: 1.0) { $0.intensity = $1 },
        item("sepia", "棕褐复古", "胶片", { SepiaToneFilter() }),
        item("monochrome", "黑白", "胶片", { MonochromeFilter() },
             param: "强度", range: 0.0...1.0, def: 1.0) { $0.intensity = $1 },
        item("vignette", "暗角", "胶片", { Vignette() },
             param: "范围", range: 0.2...1.0, def: 0.75) { $0.end = $1 },
        item("haze", "薄雾", "胶片", { Haze() },
             param: "雾度", range: 0.0...1.0, def: 0.3) { $0.distance = $1 },

        // 风格
        item("inversion", "反色", "风格", { ColorInversion() }),
        item("posterize", "海报化", "风格", { Posterize() },
             param: "色阶数", range: 2.0...30.0, def: 10.0) { $0.colorLevels = $1 },
        item("solarize", "日光化", "风格", { Solarize() },
             param: "阈值", range: 0.0...1.0, def: 0.5) { $0.threshold = $1 },
        item("falsecolor", "伪彩", "风格", { FalseColor() }),
        item("cga", "CGA 复古", "风格", { CGAColorspaceFilter() }),

        // 特效
        item("gaussianblur", "高斯模糊", "特效", { GaussianBlur() },
             param: "模糊半径", range: 0.0...20.0, def: 2.0) { $0.blurRadiusInPixels = $1 },
        item("pixellate", "像素化", "特效", { Pixellate() },
             param: "像素大小", range: 0.002...0.08, def: 0.015) { $0.fractionalWidthOfAPixel = $1 },
        item("halftone", "半色调", "特效", { HalfTone() },
             param: "网点大小", range: 0.004...0.06, def: 0.012) { $0.fractionalWidthOfAPixel = $1 },
        item("swirl", "漩涡", "特效", { SwirlDistortion() },
             param: "角度", range: -6.0...6.0, def: 1.5) { $0.angle = $1 },
        item("bulge", "凸镜", "特效", { BulgeDistortion() },
             param: "畸变", range: -1.0...1.0, def: 0.5) { $0.scale = $1 },
        item("zoomblur", "缩放模糊", "特效", { ZoomBlur() },
             param: "强度", range: 0.0...0.5, def: 0.1) { $0.blurSize = $1 },

        // 艺术
        item("sketch", "素描", "艺术", { Sketch() },
             param: "线条强度", range: 0.0...3.0, def: 1.0) { $0.edgeStrength = $1 },
        item("toon", "卡通", "艺术", { ToonFilter() },
             param: "色阶", range: 2.0...20.0, def: 10.0) { $0.quantizationLevels = $1 },
        item("sobel", "边缘检测", "艺术", { SobelEdgeDetection() },
             param: "边缘强度", range: 0.0...3.0, def: 1.0) { $0.edgeStrength = $1 },
        item("kuwahara", "油画", "艺术", { KuwaharaFilter() },
             param: "笔触半径", range: 1.0...9.0, def: 3.0) { $0.radius = $1 },
        item("crosshatch", "交叉线", "艺术", { Crosshatch() },
             param: "间距", range: 0.008...0.08, def: 0.03) { $0.crossHatchSpacing = $1 },
        item("polkadot", "波点", "艺术", { PolkaDot() },
             param: "缩放", range: 0.1...1.0, def: 0.9) { $0.dotScaling = $1 },
    ]

    static func items(in group: String) -> [FilterItem] {
        all.filter { $0.group == group }
    }
}
