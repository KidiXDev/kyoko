const BASE = "https://animeone.id";
const KOTAK = "https://kotakajaib.me";

fn search(q) { parse_search(page(`${global::BASE}/browse?q=${url_encode(q)}`, global::BASE + "/")) }

fn parse_search(body) {
    let out = [];
    let seen = #{};
    for a in select(body, `a[href^="/anime/"]`) {
        let url = url_join(global::BASE, attr(a, "href"));
        if regex_match(url_parse(url).path, #"^/anime/[a-z0-9-]+/?$"#) == () || seen.contains(url) { continue; }
        let poster = select(a.html, "[data-poster] img[alt]");
        if poster.is_empty() { continue; }
        let name = clean_sub_indo(attr(poster[0], "alt"));
        if name == "" { continue; }
        let src = attr(poster[0], "src");
        let image = if src == "" { "" } else { url_join(global::BASE, src) };
        if !image.starts_with("https://") && !image.starts_with("http://") { image = ""; }
        seen[url] = true;
        out.push(#{ name: name, url: url, image: image });
    }
    out
}

fn episodes(url) {
    let out = parse_episodes(page(url, global::BASE + "/"), url);
    if out.is_empty() { throw "AnimeOne: no episodes found"; }
    out
}

fn parse_episodes(body, series) {
    let series_match = regex_match(url_parse(series).path, #"^/anime/([a-z0-9-]+)/?$"#);
    if series_match == () { return []; }
    let prefix = `/watch/${series_match[1]}/episode/`;
    let out = [];
    let seen = #{};
    for a in select(body, `a[href^="/watch/"]`) {
        let href = attr(a, "href");
        if !href.starts_with(prefix) { continue; }
        let m = regex_match(href.sub_string(prefix.len()), #"^(\d{1,9})/?$"#);
        if m == () { continue; }
        let num = parse_int(m[1]);
        if seen.contains(m[1]) { continue; }
        seen[m[1]] = true;
        out.push(#{ num: num, url: url_join(global::BASE, href), title: `Episode ${num}` });
    }
    out
}

fn kotak_player(body) {
    for script in select(body, `script[type="application/ld+json"]`) {
        let data = json_parse(script.html);
        if type_of(data) != "map" || data["@type"] != "VideoObject" || type_of(data?.embedUrl) != "string" { continue; }
        let p = url_parse(data.embedUrl);
        if p != () && p.origin == global::KOTAK && regex_match(p.path, #"^/embed/[A-Za-z0-9_-]+$"#) != () {
            return global::KOTAK + p.path;
        }
    }
    throw "AnimeOne: no supported Kotak player";
}

// shortcut: only Streamtape mirrors are supported; add a resolver when another host is needed.
fn kotak_options(body) {
    let player = select(body, "#kp[data-token]");
    if player.is_empty() { throw "AnimeOne: Kotak player data is missing"; }
    let out = [];
    for button in select(player[0].html, "button[data-p]:not([data-label])") {
        let option = attr(button, "data-p");
        let m = regex_match(option, #"^streamtape-(\d{3,4})$"#);
        if m != () { out.push(#{ option: option, height: parse_int(m[1]) }); }
    }
    #{ token: attr(player[0], "data-token"), options: out }
}

fn streamtape_url(url) {
    let p = url_parse(url);
    p != () && ["https", "http"].contains(p.scheme) && ["streamtape.net", "streamtape.com"].contains(p.host)
}

fn streamtape_media(body, embed) {
    // Read the URL assembled by the player without executing page scripts.
    let m = regex_match(body, #"getElementById\(['"]robotlink['"]\)\.innerHTML\s*=\s*['"]([^'"]+)['"]\s*\+\s*\(['"]([^'"]+)['"]\)((?:\.substring\(\d{1,3}\))+)"#);
    if m == () { return ""; }
    let tail = m[2];
    for part in m[3].split(".substring(") {
        if part != "" { tail = tail.sub_string(parse_int(part.sub_string(0, part.len() - 1))); }
    }
    let url = url_join(embed, html_decode(m[1] + tail));
    if !streamtape_url(url) || url_parse(url).path != "/get_video" { return ""; }
    url
}

fn episode_player(url) { kotak_player(page(url, global::BASE + "/")) }

fn heights(url) {
    let player = episode_player(url);
    kotak_options(fetch(player, #{ referer: url }).body).options.map(|s| s.height)
}

fn stream(url, quality) {
    let player = episode_player(url);
    let data = kotak_options(fetch(player, #{ referer: url }).body);
    let last_err = "";
    for option in sort_by_height(data.options, quality) {
        try {
            let route = `${player}/source/${option.option}?t=${url_encode(data.token)}`;
            let embed = json_parse(fetch(route, #{ referer: player }).body)?.u;
            if type_of(embed) != "string" { continue; }
            embed = url_join(player, embed);
            if !streamtape_url(embed) { continue; }
            let media = streamtape_media(fetch(embed, #{ referer: player }).body, embed);
            if media != "" && playable(media, embed) { return #{ url: media, referer: embed }; }
        } catch (err) { last_err = err; }
    }
    if last_err != "" { throw `AnimeOne: no playable Streamtape mirror (${last_err})`; }
    throw "AnimeOne: no playable Streamtape mirror";
}
