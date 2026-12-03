# -*- coding: utf-8 -*-
"""st_harvest_multi.py — 多平台 IEC 61131-3 / ST 代码采集器（v2）

相对 oss_harvest.py v1 的三处关键升级：
  1. **多平台**：GitHub（主，带 token 5000 req/h）/ GitLab / Gitee / Codeberg。
     v1 只有 GitHub 匿名（60 req/h），实际可持续采集能力差 83 倍。
  2. **单点权威队列**：v1 把队列写进 `_Staging_Raw/<当天>/candidate_queue.jsonl`，
     而 S2 读的是 `_Staging_Raw/candidate_queue.jsonl` —— 每天写的文件不同，主队列永不增长
     （实测主队列最后更新 2026-11-25，已停更 4 天）。v2 一律追加到主队列并就地去重。
  3. **增量状态**：`_Staging_Raw/_harvest_state.json` 记录每个仓的 pushed_at / 已采文件数，
     每日跑只处理"新仓 + 有新提交的仓"，配额不浪费在重复抓取上。

用法：
  python st_harvest_multi.py --daily                     # 每日全平台增量（定时任务入口）
  python st_harvest_multi.py --daily --platforms github,gitlab
  python st_harvest_multi.py --repo TcOpen/TcOpen --max-files 40
  python st_harvest_multi.py --stats
  python st_harvest_multi.py --probe                     # 只探测配额与可达性，不抓取

许可证铁律：绿区（MIT/Apache/BSD/MPL/ISC）可入队并标注；黄区（EPL/OSCAT/WTFPL/NOASSERTION）
只借语义、入队标记 idea_only；红区（GPL/AGPL/LGPL）一行代码都不入队，只记 manifest。
"""
import argparse, base64, datetime, io, json, os, sys, time, urllib.error, urllib.parse, urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import oss_harvest as H  # 复用签名抽取 / 去重 / 分类 / 缺口识别

LIB = r"C:\Library"
RAW = os.path.join(LIB, "_Staging_Raw")
CANON = os.path.join(RAW, "candidate_queue.jsonl")      # 唯一权威队列
STATE = os.path.join(RAW, "_harvest_state.json")
MANIFEST = os.path.join(RAW, "_harvest_manifest_multi.json")
TOKEN_FILE = os.path.join(LIB, "_tools", ".gh_token")
UA = "daoli-oss-hunter/2.0 (research; contact: local)"

ST_EXT = H.ST_EXT
GREEN, YELLOW, RED = H.GREEN, H.YELLOW, H.RED

# 默认检索式：覆盖开源 PLC 库、厂商样例、教学仓、中文工控社区
DEFAULT_QUERIES = [
    "OSCAT", "TcOpen", "org:PLCnext-Community", "IEC 61131-3 in:name,description",
    "codesys library in:name", "twincat library in:name",
    "plc library structured text in:description", "IEC61131-3 library", "PLCopen",
    "structured text function block", "CODESYS function block library",
    "PLC ST code", "Siemens SCL library", "modbus TCP function block IEC",
]
GITLAB_QUERIES = ["IEC 61131", "codesys", "structured text plc", "OSCAT"]
GITEE_QUERIES = ["PLC", "IEC61131", "codesys", "倍福", "西门子 SCL", "工控"]
CODEBERG_QUERIES = ["codesys", "iec61131", "plc"]

# 高价值定向仓（人工白名单，优先于检索；绿区/黄区已知）
SEED_REPOS = [
    ("github", "RWTH-EBC/AixOCAT"),
    ("github", "tkucic/brOscatLib"),
    ("github", "PLCnext-Community/PLCnext-Store-Sample-Library"),
    ("github", "TcOpen/TcOpen"),
    ("github", "gearend/StructuredText"),
    ("github", "hlcfan/PLC-libs"),
    ("github", "Serhioromano/plc-st"),
    ("github", "PLCnext-Community/sample-library"),
    ("gitlab", "plcnext/sample"),
]

# ───────────────────────── 基础 HTTP ─────────────────────────
def token():
    try:
        return io.open(TOKEN_FILE, encoding="utf-8").read().strip()
    except Exception:
        return ""


def http_json(url, auth=None, tries=3, timeout=30):
    hdr = {"User-Agent": UA, "Accept": "application/json"}
    if auth:
        hdr["Authorization"] = "Bearer " + auth
    for k in range(tries):
        try:
            req = urllib.request.Request(url, headers=hdr)
            with urllib.request.urlopen(req, timeout=timeout) as r:
                return json.loads(r.read().decode("utf-8", "replace"))
        except urllib.error.HTTPError as e:
            if e.code in (403, 429):
                wait = 15 * (k + 1)
                print("    限流 %s，等待 %ds" % (e.code, wait))
                time.sleep(wait)
                continue
            if e.code == 404:
                return None
            print("    HTTP %s %s" % (e.code, url[:100]))
            return None
        except Exception as e:
            if k == tries - 1:
                print("    网络错误 %s" % str(e)[:80])
                return None
            time.sleep(2)
    return None


def http_text(url, auth=None, timeout=30):
    hdr = {"User-Agent": UA}
    if auth:
        hdr["Authorization"] = "Bearer " + auth
    try:
        req = urllib.request.Request(url, headers=hdr)
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return r.read().decode("utf-8", "replace")
    except Exception:
        return None


# ───────────────────────── 许可证分级 ─────────────────────────
def zone_of(spdx):
    s = (spdx or "").strip()
    if s in GREEN:
        return "green"
    if s in ("GPL-2.0", "GPL-3.0", "AGPL-3.0", "GPL-2.0-only", "GPL-2.0-or-later"):
        return "red"
    if s in ("LGPL-2.1", "LGPL-3.0", "LGPL-2.1-only", "LGPL-3.0-only"):
        return "red"
    return "yellow"   # EPL / OSCAT / WTFPL / NOASSERTION / 未知


# ───────────────────────── 平台适配层 ─────────────────────────
# 每个平台实现：search(q, n) -> [repo_key]；meta(key) -> dict；tree(key) -> [paths]；file(key, path) -> text

class GitHub:
    name = "github"

    def __init__(self):
        self.tok = token()

    def search(self, q, n=8):
        d = http_json("https://api.github.com/search/repositories?q=%s&sort=stars&order=desc&per_page=%d"
                      % (urllib.parse.quote(q), n), self.tok)
        return [it["full_name"] for it in (d or {}).get("items", [])]

    def meta(self, key):
        d = http_json("https://api.github.com/repos/" + key, self.tok)
        if not d:
            return None
        return {"key": key, "full": key, "branch": d.get("default_branch", "HEAD"),
                "spdx": (d.get("license") or {}).get("spdx_id"),
                "stars": d.get("stargazers_count", 0), "pushed_at": d.get("pushed_at"),
                "url": d.get("html_url"), "desc": (d.get("description") or "")[:120]}

    def tree(self, m):
        d = http_json("https://api.github.com/repos/%s/git/trees/%s?recursive=1" % (m["full"], m["branch"]), self.tok)
        if not d:
            return []
        return [t["path"] for t in d.get("tree", [])
                if t.get("type") == "blob" and t["path"].lower().endswith(ST_EXT)
                and t.get("size", 0) < 220000]

    def file(self, m, path):
        txt = http_text("https://raw.githubusercontent.com/%s/%s/%s" % (m["full"], m["branch"], path))
        if txt:
            return txt
        d = http_json("https://api.github.com/repos/%s/contents/%s?ref=%s"
                      % (m["full"], urllib.parse.quote(path), m["branch"]), self.tok)
        if d and d.get("content"):
            return base64.b64decode(d["content"]).decode("utf-8", "replace")
        return None


class GitLab:
    name = "gitlab"
    API = "https://gitlab.com/api/v4"

    def search(self, q, n=8):
        d = http_json("%s/projects?search=%s&per_page=%d&order_by=star_count&sort=desc"
                      % (self.API, urllib.parse.quote(q), n))
        return [str(p["id"]) for p in (d or []) if p.get("default_branch")]

    def meta(self, key):
        d = http_json("%s/projects/%s" % (self.API, key))
        if not d:
            return None
        lic = ((d.get("license") or {}) or {}).get("key") or (d.get("license") or {}).get("name")
        # GitLab license key 形如 mit / apache-2.0 / gpl-3.0
        norm = {"mit": "MIT", "apache-2.0": "Apache-2.0", "bsd-3-clause": "BSD-3-Clause",
                "bsd-2-clause": "BSD-2-Clause", "mpl-2.0": "MPL-2.0", "isc": "ISC",
                "gpl-3.0": "GPL-3.0", "gpl-2.0": "GPL-2.0", "agpl-3.0": "AGPL-3.0",
                "lgpl-3.0": "LGPL-3.0", "lgpl-2.1": "LGPL-2.1"}.get(str(lic).lower(), lic)
        return {"key": key, "full": d.get("path_with_namespace"), "branch": d.get("default_branch", "main"),
                "spdx": norm, "stars": d.get("star_count", 0), "pushed_at": d.get("last_activity_at"),
                "url": d.get("web_url"), "desc": (d.get("description") or "")[:120]}

    def tree(self, m):
        out, page = [], 1
        while page <= 6:
            d = http_json("%s/projects/%s/repository/tree?recursive=true&per_page=100&page=%d"
                          % (self.API, m["key"], page))
            if not d:
                break
            out += [t["path"] for t in d if t.get("type") == "blob"
                    and t["path"].lower().endswith(ST_EXT)]
            if len(d) < 100:
                break
            page += 1
        return out[:400]

    def file(self, m, path):
        enc = urllib.parse.quote(path, safe="")
        txt = http_text("%s/projects/%s/repository/files/%s/raw?ref=%s" % (self.API, m["key"], enc, m["branch"]))
        return txt


class Gitee:
    name = "gitee"
    API = "https://gitee.com/api/v5"

    def search(self, q, n=8):
        d = http_json("%s/search/repositories?q=%s&per_page=%d&sort=stars_count&order=desc"
                      % (self.API, urllib.parse.quote(q), n))
        return [p["full_name"] for p in (d or []) if p.get("full_name")]

    def meta(self, key):
        d = http_json("%s/repos/%s" % (self.API, key))
        if not d:
            return None
        lic = d.get("license") or ""
        return {"key": key, "full": key, "branch": d.get("default_branch", "master"),
                "spdx": lic or None, "stars": d.get("stargazers_count", 0),
                "pushed_at": d.get("pushed_at"), "url": d.get("html_url"),
                "desc": (d.get("description") or "")[:120]}

    def tree(self, m):
        d = http_json("%s/repos/%s/git/trees/%s?recursive=1" % (self.API, m["full"], m["branch"]))
        if not d:
            return []
        return [t["path"] for t in d.get("tree", []) if t.get("type") == "blob"
                and t["path"].lower().endswith(ST_EXT)]

    def file(self, m, path):
        return http_text("https://gitee.com/%s/raw/%s/%s" % (m["full"], m["branch"], path))


class Codeberg:
    name = "codeberg"
    API = "https://codeberg.org/api/v1"

    def search(self, q, n=8):
        d = http_json("%s/repos/search?q=%s&limit=%d" % (self.API, urllib.parse.quote(q), n))
        return [p["full_name"] for p in ((d or {}).get("data") or [])]

    def meta(self, key):
        d = http_json("%s/repos/%s" % (self.API, key))
        if not d:
            return None
        return {"key": key, "full": key, "branch": d.get("default_branch", "main"),
                "spdx": (d.get("license") or "") or None, "stars": d.get("stars_count", 0),
                "pushed_at": d.get("updated_at"), "url": d.get("html_url"),
                "desc": (d.get("description") or "")[:120]}

    def tree(self, m):
        d = http_json("%s/repos/%s/git/trees/%s?recursive=true&per_page=200" % (self.API, m["full"], m["branch"]))
        if not d:
            return []
        return [t["path"] for t in d.get("tree", []) if t.get("type") == "blob"
                and t["path"].lower().endswith(ST_EXT)]

    def file(self, m, path):
        return http_text("https://codeberg.org/%s/raw/branch/%s/%s" % (m["full"], m["branch"], path))


PLATFORMS = {p.name: p for p in (GitHub(), GitLab(), Gitee(), Codeberg())}


# ───────────────────────── 队列与状态 ─────────────────────────
def load_state():
    if os.path.exists(STATE):
        try:
            return json.load(io.open(STATE, encoding="utf-8"))
        except Exception:
            pass
    return {"repos": {}, "runs": [], "totals": {"runs": 0, "candidates": 0, "files": 0}}


def save_state(st):
    io.open(STATE, "w", encoding="utf-8").write(json.dumps(st, ensure_ascii=False, indent=1))


def load_canon():
    rows, seen_url, seen_name = [], set(), set()
    if os.path.exists(CANON):
        for line in io.open(CANON, encoding="utf-8"):
            line = line.strip()
            if not line:
                continue
            try:
                r = json.loads(line)
            except Exception:
                continue
            rows.append(r)
            if r.get("source_url"):
                seen_url.add(r["source_url"])
            if r.get("name"):
                seen_name.add(r["name"].lower())
    return rows, seen_url, seen_name


def append_canon(items):
    if not items:
        return 0
    with io.open(CANON, "a", encoding="utf-8") as f:
        for it in items:
            f.write(json.dumps(it, ensure_ascii=False) + "\n")
    return len(items)


# ───────────────────────── 单仓采集 ─────────────────────────
def harvest_one(plat, key, max_files, names, norm, fp, st, seen_url, seen_name, force=False):
    p = PLATFORMS[plat]
    m = p.meta(key)
    if not m:
        return {"ok": False, "why": "meta 取不到", "added": 0}
    prev = st["repos"].get("%s:%s" % (plat, key))
    if prev and not force and prev.get("pushed_at") == m["pushed_at"]:
        return {"ok": True, "why": "无新提交（增量跳过）", "added": 0, "skipped": True}

    zone = zone_of(m["spdx"])
    print("  [%s] %-46s stars=%-5s spdx=%-14s zone=%s" %
          (plat, str(m["full"])[:46], m["stars"], m["spdx"], zone))

    st["repos"]["%s:%s" % (plat, key)] = {
        "platform": plat, "full": m["full"], "spdx": m["spdx"], "zone": zone,
        "stars": m["stars"], "pushed_at": m["pushed_at"], "url": m["url"],
        "last_run": datetime.datetime.now().astimezone().isoformat(timespec="seconds"),
        "files": 0, "added": 0,
    }
    if zone == "red":
        st["repos"]["%s:%s" % (plat, key)]["note"] = "红区：只读思想，代码不入队"
        return {"ok": True, "why": "红区隔离", "added": 0}

    paths = p.tree(m)[:max_files]
    if not paths:
        return {"ok": True, "why": "树中无 ST 文件", "added": 0}

    added, fetched = [], 0
    for path in paths:
        txt = p.file(m, path)
        if not txt:
            continue
        fetched += 1
        txt = H.unwrap_tc_xml(txt)
        for s in H.extract_signatures(txt, path):
            hits, h = H.dedup(s["name"], s["inputs"], names, norm, fp)
            if set(hits) & {"name-exact", "name-normalized"}:
                continue
            url = "%s/blob/%s/%s" % (m["url"], m["branch"], path) if plat == "github" \
                else "%s/-/blob/%s/%s" % (m["url"], m["branch"], path) if plat == "gitlab" \
                else "%s/src/branch/%s/%s" % (m["url"], m["branch"], path) if plat == "codeberg" \
                else "%s/blob/%s/%s" % (m["url"], m["branch"], path)
            if url in seen_url or s["name"].lower() in seen_name:
                continue
            it = {
                "name": s["name"], "suggest_category": H.guess_category(s["name"], txt),
                "kind": s["kind"], "tier": zone, "license": m["spdx"],
                "platform": plat, "repo": m["full"], "source_url": url,
                "commit": m["pushed_at"], "extraction_point": "%s (%s)" % (s["name"], s["rel"]),
                "signature": ", ".join(s["inputs"][:8]), "loc": s["loc"], "dialect": [],
                "defense_gaps": H.gaps_of(txt),
                "dedup": {"name": "pass", "fingerprint": "new", "semantic": "todo"},
                "priority": 1 if zone == "green" else 2, "fp": h,
                "idea_only": zone == "yellow",
                "harvested_at": datetime.datetime.now().astimezone().isoformat(timespec="seconds"),
            }
            added.append(it)
            seen_url.add(url)
            seen_name.add(s["name"].lower())
            fp[h] = s["name"]

    n = append_canon(added)
    st["repos"]["%s:%s" % (plat, key)].update({"files": fetched, "added": n})
    return {"ok": True, "why": "ok", "added": n, "files": fetched}


# ───────────────────────── 主流程 ─────────────────────────
def cmd_stats():
    rows, _, _ = load_canon()
    st = load_state()
    from collections import Counter
    print("主队列（权威）：%s" % CANON)
    print("  条数 %d" % len(rows))
    print("  许可证区 %s" % dict(Counter(r.get("tier", "?") for r in rows)))
    print("  平台     %s" % dict(Counter(r.get("platform", "github") for r in rows)))
    print("  状态     %s" % dict(Counter(r.get("status", "none") for r in rows)))
    used = [r for r in rows if r.get("status") == "used"]
    live = [r for r in rows if r.get("status") not in ("used", "rejected", "dropped")]
    print("  可用（未消费未剔除） %d ｜ 已消费 %d" % (len(live), len(used)))
    print("状态文件：%d 个仓已采，累计 %d 条候选" %
          (len(st["repos"]), st["totals"].get("candidates", 0)))
    for k, v in list(st["repos"].items())[-8:]:
        print("  %-50s %s zone=%s added=%s" % (k[:50], str(v.get("pushed_at"))[:10], v.get("zone"), v.get("added")))


def cmd_probe():
    print("=== 平台可达性与配额 ===")
    g = GitHub()
    rl = http_json("https://api.github.com/rate_limit", g.tok)
    if rl:
        c = rl["resources"]
        print("GitHub   core=%d/h search=%d/min  token=%s" %
              (c["core"]["limit"], c["search"]["limit"], "有" if g.tok else "无(匿名60/h)"))
    for nm, q in (("GitLab", "IEC 61131"), ("Gitee", "PLC"), ("Codeberg", "codesys")):
        try:
            r = PLATFORMS[nm.lower()].search(q, 2)
            print("%-8s 可达，检索返回 %d 个仓" % (nm, len(r)))
        except Exception as e:
            print("%-8s 不可达：%s" % (nm, str(e)[:60]))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--daily", action="store_true", help="每日全平台增量采集")
    ap.add_argument("--platforms", default="github,gitlab,gitee,codeberg")
    ap.add_argument("--repo", action="append", default=[], help="定向仓 owner/name")
    ap.add_argument("--max-repos", type=int, default=12, help="每平台每轮最多采仓数")
    ap.add_argument("--max-files", type=int, default=14, help="每仓最多取文件数")
    ap.add_argument("--queries", default="", help="自定义检索式，; 分隔")
    ap.add_argument("--force", action="store_true", help="忽略增量状态重采")
    ap.add_argument("--stats", action="store_true")
    ap.add_argument("--probe", action="store_true")
    a = ap.parse_args()

    if a.stats:
        cmd_stats()
        return
    if a.probe:
        cmd_probe()
        return

    t0 = time.time()
    st = load_state()
    rows, seen_url, seen_name = load_canon()
    names, norm = H.load_registry_names()
    fp = H.load_fingerprints()
    # 队列已有名也进去重集，避免重复入队
    for r in rows:
        if r.get("name"):
            names.add(r["name"].lower())

    plats = [p.strip() for p in a.platforms.split(",") if p.strip() in PLATFORMS]
    run = {"started": datetime.datetime.now().astimezone().isoformat(timespec="seconds"),
           "platforms": plats, "repos": 0, "added": 0, "files": 0, "detail": []}

    # 1) 定向仓优先
    targets = []
    for plat, key in SEED_REPOS:
        if plat in plats:
            targets.append((plat, key))
    for r in a.repo:
        for plat in plats:
            targets.append((plat, r))

    # 2) 检索补充（同平台去重）
    if not a.repo:
        qmap = {"github": [q.strip() for q in a.queries.split(";") if q.strip()] or DEFAULT_QUERIES,
                "gitlab": GITLAB_QUERIES, "gitee": GITEE_QUERIES, "codeberg": CODEBERG_QUERIES}
        for plat in plats:
            got = 0
            for q in qmap[plat][:4]:
                try:
                    for key in PLATFORMS[plat].search(q, 5):
                        if (plat, key) not in targets:
                            targets.append((plat, key))
                            got += 1
                except Exception as e:
                    print("  检索异常 %s/%s: %s" % (plat, q, str(e)[:50]))
                time.sleep(1)
            print("  %s 检索补充 %d 个仓" % (plat, got))

    # 3) 逐仓采集（每平台限额）
    per_plat = {p: 0 for p in plats}
    for plat, key in targets:
        if per_plat.get(plat, 0) >= a.max_repos:
            continue
        per_plat[plat] += 1
        try:
            r = harvest_one(plat, key, a.max_files, names, norm, fp, st, seen_url, seen_name, a.force)
        except Exception as e:
            r = {"ok": False, "why": "异常 %s" % str(e)[:60], "added": 0}
            print("  异常 %s: %s" % (key, str(e)[:80]))
        run["repos"] += 1
        run["added"] += r.get("added", 0)
        run["files"] += r.get("files", 0)
        if r.get("added"):
            run["detail"].append({"repo": "%s:%s" % (plat, key), "added": r["added"], "files": r.get("files", 0)})
        print("    -> %s（新增 %d）" % (r.get("why"), r.get("added", 0)))

    H.save_fingerprints(fp)
    st["totals"]["runs"] = st["totals"].get("runs", 0) + 1
    st["totals"]["candidates"] = st["totals"].get("candidates", 0) + run["added"]
    st["totals"]["files"] = st["totals"].get("files", 0) + run["files"]
    st["runs"] = (st.get("runs") or [])[-30:] + [run]
    save_state(st)

    run["elapsed_sec"] = round(time.time() - t0, 1)
    print("\n=== 本轮采集 ===")
    print("仓 %d ｜ 文件 %d ｜ 新增候选 %d ｜ 耗时 %.1fs" %
          (run["repos"], run["files"], run["added"], run["elapsed_sec"]))
    print("主队列现值：%d 条" % len(load_canon()[0]))
    io.open(MANIFEST, "w", encoding="utf-8").write(json.dumps(
        {"last_run": run, "repos": st["repos"], "totals": st["totals"]}, ensure_ascii=False, indent=1))
    print("manifest -> %s" % MANIFEST)


if __name__ == "__main__":
    main()
