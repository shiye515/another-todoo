// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "Mantis",
    defaultLocalization: "en",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "Mantis", targets: ["Mantis"])
    ],
    targets: [
        .target(
            name: "MantisCore"
        ),
        .target(
            name: "Mantis",
            dependencies: ["MantisCore"],
            resources: [.process("Resources"), .copy("PrivacyInfo.xcprivacy")],
            swiftSettings: [.enableUpcomingFeature("IsolatedDefaultValues")]
        )
    ]
)
