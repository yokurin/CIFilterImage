//
//  CIFilterViewController.swift
//  CIFilterImage
//
//  Created by Tsubasa Hayashi on 2019/03/29.
//  Copyright © 2019 Tsubasa Hayashi. All rights reserved.
//

import UIKit

public protocol CIFilterViewControllerDelegate {
    func didFinish(_ image: UIImage)
    func didCancel()
}

open class CIFilterViewController: UIViewController {

    public var delegate: CIFilterViewControllerDelegate?

    public var image: UIImage! {
        didSet {
            if isViewLoaded, collectionView != nil {
                prepareImage()
            }
        }
    }
    public var backgroundColor: UIColor = .black
    public var textColor: UIColor = .white

    private var imageView = UIImageView(frame: CGRect.zero)
    private var collectionView: UICollectionView!
    private var cancelButton = UIButton(type: .custom)
    private var doneButton = UIButton(type: .custom)

    private var selectedFilterIndex = 0
    private var smallImage: UIImage?
    private var renderingRequestID: UUID?

    // Internal so the asynchronous selection behavior can be tested deterministically.
    // Renderers deliver their completion on the main thread.
    var renderFilter: (UIImage, Filter, @escaping (UIImage) -> Void) -> Void = { image, filter, completion in
        CIFilterService.shared.applyFilter(with: image, filter: filter, completion: completion)
    }

    override open func viewDidLoad() {
        super.viewDidLoad()
        configureLayout()
    }

    private func configureLayout() {
        view.backgroundColor = backgroundColor

        let flowLayout = UICollectionViewFlowLayout()
        flowLayout.itemSize = CGSize(width: 100, height: 144)
        flowLayout.minimumLineSpacing = 12
        flowLayout.minimumInteritemSpacing = 12
        flowLayout.sectionInset = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
        flowLayout.scrollDirection = .horizontal
        collectionView = UICollectionView(frame: CGRect.zero, collectionViewLayout: flowLayout)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = .clear
        view.addSubview(collectionView)
        collectionView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor).isActive = true
        collectionView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor).isActive = true
        collectionView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor).isActive = true
        collectionView.heightAnchor.constraint(equalToConstant: 144).isActive = true
        collectionView.register(UINib(nibName: "CIFilterCollectionViewCell", bundle: CIFilterResources.bundle), forCellWithReuseIdentifier: "CIFilterCollectionViewCell")
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.showsHorizontalScrollIndicator = false

        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.backgroundColor = .clear
        imageView.isUserInteractionEnabled = true
        imageView.contentMode = .scaleAspectFit
        imageView.image = image
        view.addSubview(imageView)
        let imageTop = imageView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor)
        imageTop.constant = 50
        imageTop.isActive = true
        imageView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor).isActive = true
        imageView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor).isActive = true
        imageView.bottomAnchor.constraint(equalTo: collectionView.topAnchor).isActive = true
        let swipeLeft = UISwipeGestureRecognizer(target: self, action: #selector(didSwipeLeft))
        swipeLeft.direction = .left
        imageView.addGestureRecognizer(swipeLeft)
        let swipeRight = UISwipeGestureRecognizer(target: self, action: #selector(didSwipeRight))
        swipeRight.direction = .right
        imageView.addGestureRecognizer(swipeRight)

        cancelButton.setTitle("Cancel", for: .normal)
        cancelButton.setTitleColor(textColor, for: .normal)
        cancelButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(cancelButton)
        let cancelTop = cancelButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor)
        cancelTop.constant = 8
        cancelTop.isActive = true
        let cancelLeading = cancelButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor)
        cancelLeading.constant = 20
        cancelLeading.isActive = true
        cancelButton.addTarget(self, action: #selector(cancelButtonTapped), for: .touchUpInside)

        doneButton.setTitle("Done", for: .normal)
        doneButton.setTitleColor(textColor, for: .normal)
        doneButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(doneButton)
        let doneTop = doneButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor)
        doneTop.constant = 8
        doneTop.isActive = true
        let doneTrailing = doneButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor)
        doneTrailing.constant = -20
        doneTrailing.isActive = true
        doneButton.addTarget(self, action: #selector(doneButtonTapped), for: .touchUpInside)

        prepareImage()
    }

    private func prepareImage() {
        renderingRequestID = nil
        selectedFilterIndex = 0
        imageView.image = image
        doneButton.isEnabled = image != nil
        if let sourceImage = image {
            smallImage = UIImage.resize(with: sourceImage, ratio: 0.2)
        } else {
            smallImage = nil
        }
        collectionView.reloadData()
    }

    @objc private func cancelButtonTapped() {
        renderingRequestID = nil
        delegate?.didCancel()
        dismiss(animated: true, completion: nil)
    }

    @objc private func doneButtonTapped() {
        guard renderingRequestID == nil, let result = imageView.image else { return }
        delegate?.didFinish(result)
        dismiss(animated: true, completion: nil)
    }

    @objc private func didSwipeLeft() {
        guard !Filter.all.isEmpty else { return }
        selectFilter(at: (selectedFilterIndex + 1) % Filter.all.count)
    }

    @objc private func didSwipeRight() {
        guard !Filter.all.isEmpty else { return }
        selectFilter(at: (selectedFilterIndex + Filter.all.count - 1) % Filter.all.count)
    }

    private func selectFilter(at index: Int) {
        guard Filter.all.indices.contains(index) else { return }
        selectedFilterIndex = index
        applyFilterImageView()
        collectionView.reloadData()
        scrollTo(index: index)
    }

    private func applyFilterImageView() {
        // Invalidate every previous render, including when switching back to Normal.
        renderingRequestID = nil
        guard let sourceImage = image else {
            imageView.image = nil
            doneButton.isEnabled = false
            return
        }

        let filter = Filter.all[selectedFilterIndex]
        guard filter.ciFilterName != nil else {
            imageView.image = sourceImage
            doneButton.isEnabled = true
            return
        }

        let requestID = UUID()
        renderingRequestID = requestID
        doneButton.isEnabled = false
        renderFilter(sourceImage, filter) { [weak self] filteredImage in
            guard let self = self, self.renderingRequestID == requestID else { return }
            self.imageView.image = filteredImage
            self.renderingRequestID = nil
            self.doneButton.isEnabled = true
        }
    }

}

extension CIFilterViewController: UICollectionViewDataSource, UICollectionViewDelegate
{
    public func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "CIFilterCollectionViewCell", for: indexPath) as! CIFilterCollectionViewCell
        let filter = Filter.all[indexPath.row]
        let isSelected = indexPath.row == selectedFilterIndex
        let requestID = cell.configure(filter: filter, textColor: textColor, isSelected: isSelected)
        guard let sourceImage = smallImage else { return cell }
        DispatchQueue.global(qos: .utility).async { [weak cell] in
            let filteredImage = autoreleasepool {
                CIFilterService.shared.applyFilter(with: sourceImage, filter: filter)
            }
            DispatchQueue.main.async {
                cell?.setImage(with: filteredImage, for: requestID)
            }
        }
        return cell
    }

    public func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return Filter.all.count
    }

    public func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        selectFilter(at: indexPath.item)
    }
    func scrollTo(index: Int) {
        guard index >= 0, index < collectionView.numberOfItems(inSection: 0) else { return }
        let indexPath = IndexPath(item: index, section: 0)
        collectionView.scrollToItem(at: indexPath, at: .centeredHorizontally, animated: true)
    }
}

enum CIFilterResources {
    static var bundle: Bundle {
        #if SWIFT_PACKAGE
        return .module
        #else
        let frameworkBundle = Bundle(for: CIFilterViewController.self)
        // CocoaPods uses a resource bundle; Carthage/manual frameworks embed the nib directly.
        for bundle in [frameworkBundle, Bundle.main] {
            if let url = bundle.url(forResource: "CIFilterImageResources", withExtension: "bundle"),
                let resources = Bundle(url: url) {
                return resources
            }
        }
        return frameworkBundle
        #endif
    }
}
