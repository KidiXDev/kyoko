const BASE = "https://tv.ogiru.net";

fn search(q) {
    parse_search(fetch(`${global::BASE}/api/search/?q=${url_encode(q)}&limit=20`, #{ referer: global::BASE + "/" }).body)
}

fn parse_search(body) {
    let items = json_parse(body)?.results;
    if type_of(items) != "array" { throw "OGIRU: invalid search response"; }
    let out = [];
    for item in items {
        if type_of(item?.slug) != "string" || regex_match(item.slug, #"^[a-z0-9-]+$"#) == () || type_of(item?.title) != "string" { continue; }
        let name = clean_sub_indo(item.title);
        if name == "" { continue; }
        let image = item?.thumbnailUrl ?? item?.coverUrl ?? "";
        out.push(#{ name: name, url: `${global::BASE}/anime/${item.slug}/`, image: if type_of(image) == "string" && image != "" { url_join(global::BASE, image) } else { "" } });
    }
    out
}

fn episodes(url) {
    let body = page(url, global::BASE + "/");
    for a in select(body, `.space-y-1 > a[href*="-episode-"]`) {
        let p = url_parse(url_join(url, attr(a, "href")));
        if p == () || p.origin != global::BASE { continue; }
        let m = regex_match(p.path, #"^/([a-z0-9-]+-episode-[a-z0-9-]+)/?$"#);
        if m == () { continue; }
        let list = parse_playlist(fetch(`${global::BASE}/api/playlist/?slug=${m[1]}`, #{ referer: url }).body);
        if !list.is_empty() { return list; }
        break;
    }
    throw "OGIRU: no episodes found";
}

fn parse_playlist(body) {
    let items = json_parse(body)?.episodes;
    if type_of(items) != "array" { throw "OGIRU: invalid playlist response"; }
    let out = [];
    let seen = #{};
    for item in items {
        let slug = item?.slug;
        let num = item?.episodeNumber;
        if type_of(slug) != "string" || regex_match(slug, #"^[a-z0-9-]+$"#) == () || seen.contains(slug) { continue; }
        if type_of(num) != "string" || regex_match(num, #"^\d{1,9}$"#) == () { continue; }
        num = parse_int(num);
        if num < 1 { continue; }
        seen[slug] = true;
        out.push(#{ num: num, url: `${global::BASE}/${slug}/`, title: `Episode ${num}` });
    }
    out
}

fn episode_id(body) {
    let m = regex_match(body, #"\\?"episodeId\\?"\s*:\s*(\d+)"#);
    if m == () { throw "OGIRU: no episode ID on player page"; }
    m[1]
}

fn parse_mirrors(body) {
    let items = json_parse(body)?.mirrors;
    if type_of(items) != "array" { throw "OGIRU: invalid mirror response"; }
    let out = [];
    for item in items {
        if !["mp4", "raw", "hls"].contains(item?.embedType) || type_of(item?.embedUrl) != "string" { continue; }
        let p = url_parse(item.embedUrl);
        if p == () || !["http", "https"].contains(p.scheme) || p.host == "" { continue; }
        out.push(#{ url: item.embedUrl, height: height_of(item?.quality ?? "") });
    }
    out
}

fn mirrors(url) {
    let cached = cache_get(url);
    if cached != () { return cached; }
    let id = episode_id(page(url, global::BASE + "/"));
    let out = parse_mirrors(fetch(`${global::BASE}/api/video-mirrors/?e=${id}`, #{ referer: url }).body);
    cache_set(url, out, 600);
    out
}

fn heights(url) { mirrors(url).map(|m| m.height) }

fn stream(url, quality) {
    for m in sort_by_height(mirrors(url), quality) {
        if playable(m.url, global::BASE + "/") { return #{ url: m.url, referer: global::BASE + "/" }; }
    }
    throw "OGIRU: no playable mirror";
}
