// swift-tools-version:5.9
// The Flutter plugin around Hamla's iOS SDK (github.com/usehamla/hamla-ios).
import PackageDescription

let package = Package(
    name: "hamla_flutter",
    platforms: [.iOS("15.0")],
    products: [.library(name: "hamla_flutter", targets: ["hamla"])],
    dependencies: [
        // In this repo. Once the SDK is published, this becomes its public URL.
        .package(name: "Hamla", path: "../../../ios"),
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
    ],
    targets: [
        .target(name: "hamla_flutter", dependencies: [
            .product(name: "Hamla", package: "Hamla"),
            .product(name: "FlutterFramework", package: "FlutterFramework"),
        ]),
    ]
)
