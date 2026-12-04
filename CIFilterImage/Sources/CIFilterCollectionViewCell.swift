//
//  CIFilterCollectionViewCell.swift
//  CIFilterImage
//
//  Created by Tsubasa Hayashi on 2019/03/29.
//  Copyright © 2019 Tsubasa Hayashi. All rights reserved.
//

import UIKit

class CIFilterCollectionViewCell: UICollectionViewCell {

    @IBOutlet private var filterNameLabel: UILabel!
    @IBOutlet private var imageView: UIImageView!
    private var imageRequestID = UUID()

    override func prepareForReuse() {
        super.prepareForReuse()
        imageRequestID = UUID()
        imageView.image = nil
        filterNameLabel.text = nil
    }

    @discardableResult
    func configure(filter: Filter, textColor: UIColor, isSelected: Bool) -> UUID {
        imageRequestID = UUID()
        imageView.image = nil
        filterNameLabel.text = filter.name
        filterNameLabel.textColor = textColor
        filterNameLabel.font = isSelected ? UIFont.boldSystemFont(ofSize: 14) : UIFont.systemFont(ofSize: 14, weight: .thin)
        return imageRequestID
    }

    func setImage(with image: UIImage?, for requestID: UUID) {
        guard imageRequestID == requestID else { return }
        imageView.image = image
    }
}
