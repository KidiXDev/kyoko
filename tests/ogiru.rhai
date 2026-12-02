fn test_search_and_playlist() {
    let body = #"{"results":[{"slug":"one-piece-subtitle-indonesia","title":"One Piece Sub Indo","thumbnailUrl":"/cover.webp"},{"slug":"bad/path","title":"Invalid"}]}"#;
    assert_eq(parse_search(body), [#{ name: "One Piece", url: global::BASE + "/anime/one-piece-subtitle-indonesia/", image: global::BASE + "/cover.webp" }]);
    let list = #"{"episodes":[{"slug":"one-piece-batch","episodeNumber":"0"},{"slug":"one-piece-episode-1180","episodeNumber":"1180"},{"slug":"one-piece-episode-1180","episodeNumber":"1180"},{"slug":"bad/path","episodeNumber":"1"}]}"#;
    assert_eq(parse_playlist(list), [#{ num: 1180, url: global::BASE + "/one-piece-episode-1180/", title: "Episode 1180" }]);
}

fn test_episode_id_and_mirrors() {
    assert_eq(episode_id(#"<script>self.__next_f.push([1,"{\"episodeId\":10867}"])</script>"#), "10867");
    let body = #"{"mirrors":[{"embedType":"mp4","embedUrl":"https://example.test/one-piece.mp4","quality":"1080p"},{"embedType":"iframe","embedUrl":"https://example.test/player","quality":"720p"},{"embedType":"raw","embedUrl":"javascript:bad","quality":"480p"}]}"#;
    assert_eq(parse_mirrors(body), [#{ url: "https://example.test/one-piece.mp4", height: 1080 }]);
}
