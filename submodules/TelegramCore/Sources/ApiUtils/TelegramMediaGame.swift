import Foundation
import Postbox
internal import TelegramApi


extension PhnogramMediaGame {
    convenience init(apiGame: Api.Game) {
        switch apiGame {
            case let .game(gameData):
                let (id, accessHash, shortName, title, description, photo, document) = (gameData.id, gameData.accessHash, gameData.shortName, gameData.title, gameData.description, gameData.photo, gameData.document)
                var file: PhnogramMediaFile?
                if let document = document {
                    file = phnogramMediaFileFromApiDocument(document, altDocuments: [])
                }
                self.init(gameId: id, accessHash: accessHash, name: shortName, title: title, description: description, image: phnogramMediaImageFromApiPhoto(photo), file: file)
        }
    }
}
