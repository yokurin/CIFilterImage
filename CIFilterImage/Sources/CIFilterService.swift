//
//  CIFilterService.swift
//  CIFilterImage
//
//  Created by Tsubasa Hayashi on 2019/03/29.
//  Copyright © 2019 Tsubasa Hayashi. All rights reserved.
//

import UIKit
import CoreImage

final class CIFilterService {

    static let shared: CIFilterService = .init()

    private init () {}

    private let context = CIContext(options: nil)
    private let renderingQueue = DispatchQueue(label: "CIFilterImage.rendering", qos: .userInitiated)

    func applyFilter(with image: UIImage, filter: Filter) -> UIImage {
        guard let ciFilterName = filter.ciFilterName,
            let ciFilter = CIFilter(name: ciFilterName),
            ciFilter.inputKeys.contains(kCIInputImageKey) else {
            return image
        }

        // Keep the original pixels and carry UIImage's display orientation separately.
        let sourceImage = image.cgImage.map { CIImage(cgImage: $0) } ?? image.ciImage
        guard let source = sourceImage,
            !source.extent.isEmpty,
            !source.extent.isInfinite,
            !source.extent.isNull,
            source.extent.minX.isFinite,
            source.extent.minY.isFinite,
            source.extent.width.isFinite,
            source.extent.height.isFinite else {
            return image
        }

        ciFilter.setDefaults()
        ciFilter.setValue(source, forKey: kCIInputImageKey)
        guard let output = ciFilter.outputImage,
            let renderedImage = context.createCGImage(output, from: source.extent) else {
            return image
        }

        return UIImage(cgImage: renderedImage, scale: image.scale, orientation: image.imageOrientation)
    }

    /// Renders off the main thread and delivers the result on the main queue.
    func applyFilter(with image: UIImage, filter: Filter, completion: @escaping (UIImage) -> Void) {
        renderingQueue.async {
            let filteredImage = autoreleasepool {
                self.applyFilter(with: image, filter: filter)
            }
            DispatchQueue.main.async {
                completion(filteredImage)
            }
        }
    }
}

extension UIImage {
    static func resize(with image: UIImage, ratio: CGFloat = 0.2) -> UIImage {
        guard ratio.isFinite, ratio > 0, ratio <= 1,
            image.size.width.isFinite, image.size.height.isFinite,
            image.size.width > 0, image.size.height > 0 else {
            return image
        }

        // A tiny input must still have at least one pixel after resizing.
        let minimumDimension = 1 / image.scale
        let resizedSize = CGSize(
            width: max(minimumDimension, image.size.width * ratio),
            height: max(minimumDimension, image.size.height * ratio)
        )
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = image.scale
        return UIGraphicsImageRenderer(size: resizedSize, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: resizedSize))
        }
    }
}
