// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "InvoiceManager",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "InvoiceManager", targets: ["InvoiceManager"])
    ],
    targets: [
        .executableTarget(
            name: "InvoiceManager",
            path: "Sources/InvoiceManager"
        )
    ]
)
