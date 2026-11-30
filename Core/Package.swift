// swift-tools-version:5.9
import PackageDescription

// The rules of AMS Calendar Menu, free of screens and of Apple's calendar store, so they can be tested in seconds:
//   swift test --package-path Core
let package = Package(
    name: "CalendarMenuCore",
    platforms: [.macOS(.v14)],
    products: [.library(name: "CalendarMenuCore", targets: ["CalendarMenuCore"])],
    targets: [
        .target(name: "CalendarMenuCore"),
        .testTarget(name: "CalendarMenuCoreTests", dependencies: ["CalendarMenuCore"]),
    ]
)
