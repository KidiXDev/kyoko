fn test_search_and_episodes() {
    let series = "https://layaranime.net/one-piece";
    let results = parse_search(`<a itemprop="url" href="/one-piece" title="One Piece Sub Indo">
        <picture><img src="https://img.ablink.sbs/cover.webp"></picture></a>
        <a itemprop="url" href="${series}" title="Duplicate"></a>
        <a itemprop="url" href="https://other.example/series" title="External"></a>`);
    assert_eq(results, [#{ name: "One Piece", url: series, image: "https://img.ablink.sbs/cover.webp" }]);
    let episodes = parse_episodes(`<a data-episode="1180" href="/one-piece/episode-1180" title="One Piece Episode 1180 Sub Indo">1180</a>
        <a data-episode="1" href="/one-piece/episode-1">1</a>
        <a data-episode="1" href="/one-piece/episode-1">Duplicate</a>
        <a data-episode="2" href="/another-series/episode-2">Other series</a>`, series);
    assert_eq(episodes, [
        #{ num: 1180, url: series + "/episode-1180", title: "One Piece Episode 1180 Sub Indo" },
        #{ num: 1, url: series + "/episode-1", title: "Episode 1" },
    ]);
}

fn test_ablink_player_and_playlist() {
    let player = "https://player.ablink.sbs/Sample-123_";
    let wrapper = global::PLAYER + "/iframe?url=" + url_encode(player);
    let body = `<iframe id="player-frame" src="${wrapper}"></iframe>
        <button data-url="/Sample-123_">Duplicate</button>
        <button data-url="https://player.ablink.sbs/iframe?url=https%3A%2F%2Fother.example%2FSample123">Other host</button>`;
    assert_eq(player_urls(body), [player]);
    assert_eq(manifest_url(`<script>var manifestUri = '/cdn/Sample123/master.m3u8';</script>`, player),
        global::PLAYER + "/cdn/Sample123/master.m3u8");
    assert_eq(manifest_url(`<script>var manifestUri = 'https://other.example/master.m3u8';</script>`, player), "");
    assert_eq(manifest_url("<p>missing player</p>", player), "");
}
