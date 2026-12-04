import XCTest
import UIKit
@testable import CIFilterImage

final class CIFilterViewControllerTests: XCTestCase {
    func testLastSelectionWinsWhenRendersFinishOutOfOrder() throws {
        let controller = makeController()
        var completions: [(UIImage) -> Void] = []
        controller.renderFilter = { _, _, completion in completions.append(completion) }
        let collection = try collectionView(in: controller)
        let done = try doneButton(in: controller)
        let preview = try previewImageView(in: controller)
        let delegate = DelegateSpy()
        controller.delegate = delegate

        controller.collectionView(collection, didSelectItemAt: IndexPath(item: 1, section: 0))
        controller.collectionView(collection, didSelectItemAt: IndexPath(item: 2, section: 0))
        XCTAssertEqual(completions.count, 2)
        XCTAssertFalse(done.isEnabled)
        try invokeTouchUpInsideAction(on: done, target: controller)
        XCTAssertNil(delegate.finishedImage)

        let latestImage = makeImage(color: .blue)
        completions[1](latestImage)
        completions[0](makeImage(color: .green))

        XCTAssertTrue(preview.image === latestImage)
        XCTAssertTrue(done.isEnabled)
        try invokeTouchUpInsideAction(on: done, target: controller)
        XCTAssertTrue(delegate.finishedImage === latestImage)
        XCTAssertEqual(delegate.finishCallCount, 1)
    }

    func testReturningToNormalInvalidatesPendingRender() throws {
        let controller = makeController()
        let original = controller.image
        var completion: ((UIImage) -> Void)?
        controller.renderFilter = { _, _, callback in completion = callback }
        let collection = try collectionView(in: controller)

        controller.collectionView(collection, didSelectItemAt: IndexPath(item: 1, section: 0))
        controller.collectionView(collection, didSelectItemAt: IndexPath(item: 0, section: 0))
        try XCTUnwrap(completion)(makeImage(color: .blue))

        XCTAssertTrue(try previewImageView(in: controller).image === original)
        XCTAssertTrue(try doneButton(in: controller).isEnabled)
    }

    func testReplacingSourceImageInvalidatesPendingRender() throws {
        let controller = makeController()
        var completion: ((UIImage) -> Void)?
        controller.renderFilter = { _, _, callback in completion = callback }
        controller.collectionView(try collectionView(in: controller), didSelectItemAt: IndexPath(item: 1, section: 0))

        let replacement = makeImage(color: .yellow)
        controller.image = replacement
        try XCTUnwrap(completion)(makeImage(color: .blue))

        XCTAssertTrue(try previewImageView(in: controller).image === replacement)
    }

    func testMissingImageKeepsDoneDisabled() throws {
        let controller = CIFilterViewController()
        controller.loadViewIfNeeded()
        let done = try doneButton(in: controller)
        XCTAssertFalse(done.isEnabled)
        XCTAssertNil(try previewImageView(in: controller).image)
    }

    func testSubclassCanLoadLibraryCellResource() throws {
        let controller = SubclassedFilterViewController()
        controller.loadViewIfNeeded()
        controller.view.frame = CGRect(x: 0, y: 0, width: 320, height: 640)
        controller.view.layoutIfNeeded()
        let collection = try collectionView(in: controller)
        collection.layoutIfNeeded()
        let cell = try XCTUnwrap(collection.cellForItem(at: IndexPath(item: 0, section: 0)))
        XCTAssertTrue(cell is CIFilterCollectionViewCell)
    }

    func testReconfiguredAndReusedCellsIgnoreOldThumbnailResults() throws {
        let nib = UINib(nibName: "CIFilterCollectionViewCell", bundle: CIFilterResources.bundle)
        let cell = try XCTUnwrap(nib.instantiate(withOwner: nil, options: nil).first as? CIFilterCollectionViewCell)
        let imageView = try XCTUnwrap(cell.contentView.subviews.compactMap { $0 as? UIImageView }.first)
        let filter = Filter(name: "Mono", ciFilterName: "CIPhotoEffectMono")
        let oldRequest = cell.configure(filter: filter, textColor: .black, isSelected: false)
        let newRequest = cell.configure(filter: filter, textColor: .black, isSelected: true)
        let newImage = makeImage(color: .blue)

        cell.setImage(with: newImage, for: newRequest)
        cell.setImage(with: makeImage(color: .green), for: oldRequest)
        XCTAssertTrue(imageView.image === newImage)

        cell.prepareForReuse()
        cell.setImage(with: newImage, for: newRequest)
        XCTAssertNil(imageView.image)
    }

    private func makeController() -> CIFilterViewController {
        let controller = CIFilterViewController()
        controller.image = makeImage(color: .red)
        controller.loadViewIfNeeded()
        controller.view.frame = CGRect(x: 0, y: 0, width: 320, height: 640)
        controller.view.layoutIfNeeded()
        return controller
    }

    private func collectionView(in controller: CIFilterViewController) throws -> UICollectionView {
        return try XCTUnwrap(controller.view.subviews.compactMap { $0 as? UICollectionView }.first)
    }

    private func previewImageView(in controller: CIFilterViewController) throws -> UIImageView {
        return try XCTUnwrap(controller.view.subviews.compactMap { $0 as? UIImageView }.first)
    }

    private func doneButton(in controller: CIFilterViewController) throws -> UIButton {
        return try XCTUnwrap(controller.view.subviews.compactMap { $0 as? UIButton }.first { $0.title(for: .normal) == "Done" })
    }

    private func invokeTouchUpInsideAction(on button: UIButton, target: NSObject) throws {
        // SwiftPM's hostless tests do not run UIApplication's action dispatcher.
        // Verify the real event wiring, then invoke that registered selector directly.
        let actions = try XCTUnwrap(button.actions(forTarget: target, forControlEvent: .touchUpInside))
        XCTAssertEqual(actions.count, 1)
        let selector = NSSelectorFromString(try XCTUnwrap(actions.first))
        XCTAssertTrue(target.responds(to: selector))
        _ = target.perform(selector)
    }

    private func makeImage(color: UIColor) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 12, height: 8), format: format).image { context in
            color.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 12, height: 8))
        }
    }
}

private final class SubclassedFilterViewController: CIFilterViewController {}

private final class DelegateSpy: CIFilterViewControllerDelegate {
    var finishedImage: UIImage?
    var finishCallCount = 0

    func didFinish(_ image: UIImage) {
        finishCallCount += 1
        finishedImage = image
    }

    func didCancel() {}
}
