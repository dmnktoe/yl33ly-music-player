import Foundation

struct Library: Decodable {
    struct Entry: Decodable {
        let id: String
    }

    let artists: [Entry]
    let albums: [Entry]
}

let library = try JSONDecoder().decode(Library.self, from: Data(contentsOf: URL(filePath: CommandLine.arguments[1])))
let target = URL(filePath: CommandLine.arguments[2])
try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)

for album in library.albums {
    let canvas = Canvas()
    guard let draw = sleeves[album.id] else { fatalError("No sleeve for \(album.id)") }
    draw(canvas)
    try canvas.write(to: target.appending(path: "al-\(album.id).jpg"))
}
for artist in library.artists {
    let canvas = Canvas()
    guard let portrait = portraits[artist.id] else { fatalError("No portrait for \(artist.id)") }
    portrait.draw(on: canvas)
    try canvas.write(to: target.appending(path: "ar-\(artist.id).jpg"))
}
