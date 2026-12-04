# CIFilterImage

[![Platform](http://img.shields.io/badge/platform-iOS-blue.svg?style=for-the-badge)](https://developer.apple.com/iphone/index.action)
[![Cocoapods](https://img.shields.io/badge/Cocoapods-compatible-brightgreen.svg?style=for-the-badge)](https://img.shields.io/badge/Cocoapods-compatible-brightgreen.svg)
[![Carthage compatible](https://img.shields.io/badge/Carthage-Compatible-brightgreen.svg?style=for-the-badge)](https://github.com/Carthage/Carthage)
[![License](http://img.shields.io/badge/license-MIT-lightgrey.svg?style=for-the-badge)](http://mit-license.org)

## Overview
CIFilterImage provides UI that can be easily filter images.  
This is wrapper of CIFilter.

## Demo
Here are some style of demos using `CIFilterImage`.

| White Theme | Black Theme |
|:---:|:---:|
| <img src="https://github.com/yokurin/CIFilterImage/blob/master/READMEResorces/white.gif"> | <img src="https://github.com/yokurin/CIFilterImage/blob/master/READMEResorces/black.gif"> |

// model: [Pintarest](https://www.pinterest.jp/pin/468304061251876816/)

## Example
Open `CIFilterImage.xcodeproj` and run `CIFilterImage-Example`.

## Usages
```swift
// Create CIFilterViewController
let vc = CIFilterViewController()
vc.image = UIImage(named: "sample")

// customize color
vc.backgroundColor = .white
vc.textColor = .black

// set delegate
vc.delegate = self

```

```swift
extension ViewController: CIFilterViewControllerDelegate {
    // Called when Done Button Tapped
    func didFinish(_ image: UIImage) {
        print("image", image)
    }
    
    // Called when Cancel Button Tapped
    func didCancel() {
        print("did Cancel")
    }
}


```

## Requirements

- iOS 11.4+
- Xcode 10.2+
- Swift 5.0+

## Installation
### Swift Package Manager

In Xcode, choose **File → Add Package Dependencies** and enter:

```
https://github.com/yokurin/CIFilterImage.git
```

Until a new release is tagged, select the `master` branch and add the `CIFilterImage` product.
Swift Package Manager installation requires Xcode 12 or later. The package includes the filter-cell resource automatically.

### CocoaPods

CIFilterImage is available through [CocoaPods](https://cocoapods.org). To install
it, simply add the following line to your Podfile:

```ruby
pod 'CIFilterImage'
```

### Carthage

You can integrate via [Carthage](https://github.com/carthage/carthage), too.
Add the following line to your `Cartfile` :

```
github "yokurin/CIFilterImage"
```

and run `carthage update`

## Filtering behavior

Set `image` before presenting the controller. If no image is set, Done remains disabled.
Filtering preserves the source image's pixel dimensions, scale, and orientation. An unsupported filter or an image that Core Image cannot render returns the original image.

Done is disabled while the selected filter is rendering, so the delegate receives the completed full-resolution selection. Changing the filter or source image ignores results from older requests. The preview fits the entire image without cropping it.

## Development and tests

On a Mac with Xcode and an iOS Simulator installed, run:

```sh
bash Scripts/test-package.sh
```

The script defaults to the latest available iPhone 16 simulator. To select another installed device:

```sh
CIFILTERIMAGE_TEST_DESTINATION='platform=iOS Simulator,name=iPhone 15,OS=latest' bash Scripts/test-package.sh
```

The regression suite covers image orientation and scale, invalid filters and empty images, tiny thumbnails, stale asynchronous results, reused cells, and nib loading from subclasses. CI also builds the existing framework project for CocoaPods/Carthage source compatibility.

## Author

Tsubasa Hayashi
- Email: yoku.rin.99@gmail.com
- [Github](https://github.com/yokurin)
- [Twitter](https://twitter.com/_yokurin)

## License

CIFilterImage is available under the MIT license. See the LICENSE file for more info.
