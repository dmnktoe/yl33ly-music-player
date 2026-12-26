import Foundation

extension TrackRow {
    public var genreList: [String] { GenreList.split(genresJoined) }
    public var moodList: [String] { GenreList.split(moodsJoined) }
}

