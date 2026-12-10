import Foundation
import SimCore

do {
    let input = FileHandle.standardInput.readDataToEndOfFile()
    let catalog = try CardCatalog.embedded()
    let output = try SiteBridge.respond(to: input, catalog: catalog)
    FileHandle.standardOutput.write(output + Data("\n".utf8))
} catch {
    FileHandle.standardError.write(Data("SiteBridge : \(error)\n".utf8))
    exit(1)
}
