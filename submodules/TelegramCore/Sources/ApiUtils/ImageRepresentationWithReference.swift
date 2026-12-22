import Foundation

public struct ImageRepresentationWithReference: Equatable {
    public let representation: PhnogramMediaImageRepresentation
    public let reference: MediaResourceReference
    
    public init(representation: PhnogramMediaImageRepresentation, reference: MediaResourceReference) {
        self.representation = representation
        self.reference = reference
    }
}


public struct VideoRepresentationWithReference: Equatable {
    public let representation: PhnogramMediaImage.VideoRepresentation
    public let reference: MediaResourceReference
    
    public init(representation: PhnogramMediaImage.VideoRepresentation, reference: MediaResourceReference) {
        self.representation = representation
        self.reference = reference
    }
}
