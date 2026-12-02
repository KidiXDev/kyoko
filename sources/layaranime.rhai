const BASE = "https://layaranime.net";
const PLAYER = "https://player.ablink.sbs";

fn search(q) { parse_search(page(`${global::BASE}/search?s=${url_encode(q)}`, global::BASE + "/")) }

fn parse_search(body) {
    let out = [];
    let seen = #{};
    for a in select(body, `a[itemprop="url"][href][title]`) {
        let url = url_join(global::BASE, attr(a, "href"));
        let p = url_parse(url);
        let name = clean_sub_indo(attr(a, "title"));
        if p == () || p.origin != global::BASE || regex_match(p.path, #"^/[a-z0-9-]+/?$"#) == () || name == "" || seen.contains(url) { continue; }
        let images = select(a.html, "img[src]");
        let image = if images.is_empty() { "" } else { url_join(global::BASE, attr(images[0], "src")) };
        if !image.starts_with("https://") && !image.starts_with("http://") { image = ""; }
        seen[url] = true;
        out.push(#{ name: name, url: url, image: image });
    }
    out
}

fn episodes(url) {
    let out = parse_episodes(page(url, global::BASE + "/"), url);
    if out.is_empty() { throw "Layaranime: no episodes found"; }
    out
}

fn parse_episodes(body, series) {
    let out = [];
    let seen = #{};
    let series_path = regex_replace(url_parse(series).path, #"/$"#, "");
    for a in select(body, "a[data-episode][href]") {
        let url = url_join(series, attr(a, "href"));
        let p = url_parse(url);
        if p == () || p.origin != global::BASE || seen.contains(url) { continue; }
        let m = regex_match(p.path, #"^(/[a-z0-9-]+)/episode-(\d{1,9})/?$"#);
        if m == () || m[1] != series_path { continue; }
        let num = parse_int(m[2]);
        let title = attr(a, "title");
        seen[url] = true;
        out.push(#{ num: num, url: url, title: if title == "" { `Episode ${num}` } else { title } });
    }
    out
}

// shortcut: only Ablink mirrors are supported; add a resolver when another host is needed.
fn player_urls(body) {
    let out = [];
    for item in select(body, "iframe#player-frame[src], button[data-url]") {
        let raw = item.attrs["data-url"] ?? item.attrs.src ?? "";
        let url = url_join(global::PLAYER, raw);
        let p = url_parse(url);
        if p == () || p.origin != global::PLAYER { continue; }
        let target = if p.path == "/iframe" { p.query.url ?? "" } else { url };
        let embed = url_parse(target);
        if embed == () || embed.origin != global::PLAYER || regex_match(embed.path, #"^/[A-Za-z0-9_-]+$"#) == () || out.contains(target) { continue; }
        out.push(target);
    }
    out
}

fn manifest_url(body, player) {
    let m = regex_match(body, #"\bmanifestUri\s*=\s*['"]([^'"]+)['"]"#);
    if m == () { return ""; }
    let url = url_join(player, html_decode(m[1]));
    let p = url_parse(url);
    if p == () || p.origin != global::PLAYER || !p.path.ends_with(".m3u8") { return ""; }
    url
}

// Ablink exposes one playlist without a named quality.
fn heights(url) { [] }

fn stream(url, quality) {
    let last_err = "";
    for player in player_urls(page(url, global::BASE + "/")) {
        try {
            let manifest = manifest_url(page(player, url), player);
            if manifest != "" && fetch(manifest, #{ referer: player }).body.starts_with("#EXTM3U") {
                return #{ url: manifest, referer: player };
            }
        } catch (err) { last_err = err; }
    }
    if last_err != "" { throw `Layaranime: no playable Ablink stream (${last_err})`; }
    throw "Layaranime: no playable Ablink stream";
}
