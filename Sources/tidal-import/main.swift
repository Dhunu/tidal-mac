import Foundation
import TidalCore

// Usage: tidal-import <export.json> <tidal.sqlite>
let args = CommandLine.arguments
guard args.count == 3 else {
    FileHandle.standardError.write(Data("Usage: tidal-import <export.json> <tidal.sqlite>\n".utf8))
    exit(2)
}
do {
    let json = try Data(contentsOf: URL(fileURLWithPath: args[1]))
    let db = try Database.open(at: args[2])
    let counts = try Importer.run(json, into: db)
    print("Imported \(counts.workspaces) workspaces, \(counts.projects) projects, \(counts.tasks) tasks")
} catch {
    FileHandle.standardError.write(Data("Import failed: \(error)\n".utf8))
    exit(1)
}
