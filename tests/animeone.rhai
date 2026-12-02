fn test_search_and_episodes() {
    let series = global::BASE + "/anime/one-piece-21";
    let body = `<a href="/anime/one-piece-21"><div data-poster><img src="/cover.webp" alt="One Piece Sub Indo"></div></a>
        <a href="/anime/related-22">Related link without a poster</a>`;
    assert_eq(parse_search(body), [#{ name: "One Piece", url: series, image: global::BASE + "/cover.webp" }]);
    let list = `<a href="/watch/one-piece-21/episode/1180">Latest</a>
        <a href="/watch/one-piece-21/episode/1180">Duplicate</a><a href="/watch/related-22/episode/1">Other series</a>`;
    assert_eq(parse_episodes(list, series), [#{ num: 1180, url: global::BASE + "/watch/one-piece-21/episode/1180", title: "Episode 1180" }]);
}

fn test_kotak_and_streamtape_players() {
    let player = global::KOTAK + "/embed/Sample123";
    let episode = `<script type="application/ld+json">{"@type":"BreadcrumbList"}</script>
        <script type="application/ld+json">{"@type":"VideoObject","embedUrl":"${player}?autoplay=1"}</script>`;
    assert_eq(kotak_player(episode), player);
    let body = `<div id="kp" data-token="test"><button data-p="streamtape-1080" data-label>Streamtape</button>
        <button data-p="streamtape-1080">1080</button><button data-p="streamtape-480">480</button>
        <button data-p="vikingfile-720">720</button></div>`;
    assert_eq(kotak_options(body), #{ token: "test", options: [#{ option: "streamtape-1080", height: 1080 }, #{ option: "streamtape-480", height: 480 }] });
    let embed = "https://streamtape.net/e/sample";
    let script = `<script>document.getElementById('robotlink').innerHTML = '//strea' + ('abcdmtape.net/get_video?id=sample&token=test').substring(2).substring(2);</script>`;
    assert_eq(streamtape_media(script, embed), "https://streamtape.net/get_video?id=sample&token=test");
    script.replace("mtape.net", "m.example");
    assert_eq(streamtape_media(script, embed), "");
    assert_eq(streamtape_media("<video></video>", embed), "");
}
