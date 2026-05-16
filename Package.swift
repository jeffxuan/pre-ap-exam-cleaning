// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "ExamClean",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "examclean", targets: ["ExamClean"])
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "ExamClean",
            path: "Sources/ExamClean"
        )
    ]
)
