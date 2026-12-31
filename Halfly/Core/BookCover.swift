import Foundation
import ImageIO
import UniformTypeIdentifiers

enum CoverArt: String, CaseIterable, Codable {
    case home = "Home", trip = "Trip", coast = "Coast"
    case garden = "Garden", cafe = "Cafe", camp = "Camp"

    var title: String {
        switch self {
        case .home: "山间小屋"
        case .trip: "自驾旅行"
        case .coast: "海岸灯塔"
        case .garden: "花园小猫"
        case .cafe: "街角咖啡馆"
        case .camp: "林间露营"
        }
    }
}

enum BookCover: Codable, Equatable {
    case art(CoverArt)
    case photo(Data)

    private static let maxSide = 1200

    // 右侧三分之二为照片区域。先校正方向并缩小，再只保存居中的 4:3 画面。
    static func fromPhoto(_ data: Data) -> BookCover? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxSide
        ]
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        let unit = min(image.width / 4, image.height / 3)
        let rect = CGRect(x: (image.width - 4 * unit) / 2, y: (image.height - 3 * unit) / 2,
                          width: 4 * unit, height: 3 * unit)
        let jpeg = NSMutableData()
        guard unit > 0, let crop = image.cropping(to: rect),
              let destination = CGImageDestinationCreateWithData(jpeg, UTType.jpeg.identifier as CFString, 1, nil)
        else { return nil }
        CGImageDestinationAddImage(destination, crop, [kCGImageDestinationLossyCompressionQuality: 0.8] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return .photo(jpeg as Data)
    }

    var isValid: Bool {
        guard case .photo(let data) = self else { return true }
        // 截断的 JPEG 也可能读到尺寸，检查导出时写入的图像结束标记。
        guard data.count <= 2_000_000, data.suffix(2) == Data([0xFF, 0xD9]),
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetType(source) == UTType.jpeg.identifier as CFString,
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return false }
        return image.width <= Self.maxSide && image.width * 3 == image.height * 4
    }
}
