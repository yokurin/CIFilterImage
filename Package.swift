// swift-tools-version:5.3
import PackageDescription

let package = Package(
    name: "CIFilterImage",
    platforms: [.iOS("11.4")],
    products: [
        .library(name: "CIFilterImage", targets: ["CIFilterImage"])
    ],
    targets: [
        .target(
            name: "CIFilterImage",
            path: "CIFilterImage/Sources",
            exclude: ["CIFilterImage.h"],
            resources: [.process("CIFilterCollectionViewCell.xib")]
        ),
        .testTarget(
            name: "CIFilterImageTests",
            dependencies: ["CIFilterImage"],
            path: "Tests/CIFilterImageTests"
        )
    ]
)
