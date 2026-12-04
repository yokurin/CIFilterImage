import XCTest
import UIKit
import CoreImage
@testable import CIFilterImage

final class CIFilterServiceTests: XCTestCase {
    func testFilteringPreservesPixelDimensionsScaleAndEveryOrientation() throws {
        let pixels = try XCTUnwrap(makeImage().cgImage)
        let orientations: [UIImage.Orientation] = [
            .up, .down, .left, .right,
            .upMirrored, .downMirrored, .leftMirrored, .rightMirrored
        ]

        for orientation in orientations {
            let image = UIImage(cgImage: pixels, scale: 3, orientation: orientation)
            let result = CIFilterService.shared.applyFilter(
                with: image, filter: Filter(name: "Mono", ciFilterName: "CIPhotoEffectMono")
            )

            XCTAssertFalse(result === image, "The supported filter should render a new image")
            XCTAssertEqual(result.cgImage?.width, pixels.width)
            XCTAssertEqual(result.cgImage?.height, pixels.height)
            XCTAssertEqual(result.scale, 3)
            XCTAssertEqual(result.imageOrientation, orientation)
            XCTAssertEqual(result.size, image.size)
            XCTAssertNotNil(result.pngData())
        }
    }

    func testUnsupportedFiltersAndMissingInputsReturnOriginalImage() {
        let image = makeImage()
        for name in ["NoSuchCoreImageFilter", "CIConstantColorGenerator", "CIBlendWithMask"] {
            let result = CIFilterService.shared.applyFilter(
                with: image, filter: Filter(name: name, ciFilterName: name)
            )
            XCTAssertTrue(result === image, name)
        }
    }

    func testEmptyImageDoesNotCrash() {
        let image = UIImage()
        let result = CIFilterService.shared.applyFilter(
            with: image, filter: Filter(name: "Sepia", ciFilterName: "CISepiaTone")
        )
        XCTAssertTrue(result === image)
        XCTAssertTrue(UIImage.resize(with: image) === image)
    }

    func testCIImageBackedInputCanBeFiltered() {
        let pixels = CIImage(color: CIColor(red: 1, green: 0, blue: 0))
            .cropped(to: CGRect(x: 0, y: 0, width: 12, height: 8))
        let image = UIImage(ciImage: pixels, scale: 2, orientation: .right)
        let result = CIFilterService.shared.applyFilter(
            with: image, filter: Filter(name: "Mono", ciFilterName: "CIPhotoEffectMono")
        )

        XCTAssertEqual(result.cgImage?.width, 12)
        XCTAssertEqual(result.cgImage?.height, 8)
        XCTAssertEqual(result.scale, 2)
        XCTAssertEqual(result.imageOrientation, .right)
    }

    func testBlurOutputIsCroppedToOriginalPixelDimensions() throws {
        let image = makeImage()
        let result = CIFilterService.shared.applyFilter(
            with: image, filter: Filter(name: "Blur", ciFilterName: "CIGaussianBlur")
        )
        let pixels = try XCTUnwrap(result.cgImage)
        XCTAssertEqual(pixels.width, image.cgImage?.width)
        XCTAssertEqual(pixels.height, image.cgImage?.height)
    }

    func testTinyThumbnailsKeepAtLeastOnePixel() throws {
        let image = makeImage(size: CGSize(width: 1, height: 1))
        let thumbnail = UIImage.resize(with: image)
        let pixels = try XCTUnwrap(thumbnail.cgImage)
        XCTAssertGreaterThanOrEqual(pixels.width, 1)
        XCTAssertGreaterThanOrEqual(pixels.height, 1)
    }

    func testInvalidThumbnailRatiosReturnOriginalImage() {
        let image = makeImage()
        let invalidRatios: [CGFloat] = [0, -1, .nan, .infinity, 2]
        for ratio in invalidRatios {
            XCTAssertTrue(UIImage.resize(with: image, ratio: ratio) === image)
        }
    }

    func testDifferentCoreImageFiltersWithSameLabelAreNotEqual() {
        XCTAssertNotEqual(
            Filter(name: "Effect", ciFilterName: "CIPhotoEffectMono"),
            Filter(name: "Effect", ciFilterName: "CISepiaTone")
        )
    }

    private func makeImage(size: CGSize = CGSize(width: 12, height: 8)) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
    }
}
