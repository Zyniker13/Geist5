// swift-tools-version:5.10
import PackageDescription

let package = Package(
  name: "swift-date-format",
  platforms: [
    .macOS(.v13),
    .iOS(.v16),
  ],
  products: [
    .library(name: "DateFormat", targets: ["DateFormat"]),
  ],
  dependencies: [
    .package(url: "https://github.com/BITS-Freeware/swift-tz", exact: "0.1.1"),
  ],
  targets: [
    .target(
      name: "DateFormat",
      dependencies: [
        .product(name: "TZ", package: "swift-tz"),
        .product(name: "TZData", package: "swift-tz"),
      ]
    ),
    .testTarget(
      name: "DateFormatTests",
      dependencies: ["DateFormat"]
    ),
    .testTarget(
      name: "ConformanceTests",
      dependencies: ["DateFormat"]
    ),
  ]
)
