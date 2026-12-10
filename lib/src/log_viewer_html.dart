/// Placeholder inside [logViewerHtml] that is replaced with the current logs
/// (a JSON array) when the page is served.
const String logViewerLogsPlaceholder = '/*__HTTP_LOGGER_LOGS__*/[]';

/// The single-page log viewer served at `/logs`.
///
/// Kept as a raw string so the embedded JavaScript can use `${...}` template
/// literals without Dart interpolation escaping.
const String logViewerHtml = r'''
<!DOCTYPE html>
<html lang="en" data-theme="light">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>HTTP Logger</title>
<script>
  (function () {
    var t = 'light';
    try { t = JSON.parse(localStorage.getItem('hl.theme')) || 'light'; } catch (e) {}
    var dark = t === 'dark' || (t === 'system' && window.matchMedia && matchMedia('(prefers-color-scheme: dark)').matches);
    document.documentElement.setAttribute('data-theme', dark ? 'dark' : 'light');
  })();
</script>
<style>
  :root {
    --bg: #f5f6f8; --panel: #ffffff; --panel-2: #f6f8fa; --hover: #f1f3f6;
    --border: #dde1e6; --border-strong: #c3cad3;
    --text: #0f172a; --muted: #334155; --faint: #556274;
    --accent: #2563eb; --accent-hover: #1d4ed8; --accent-soft: rgba(37, 99, 235, .10); --on-accent: #fff;
    --selected: #d3e2ff; --selected-hover: #c7daff; --selected-bar: #1d4ed8;
    --pending-row: #fff6dc; --pending-row-hover: #ffefc2;
    --code-bg: #f8fafc;
    --ok: #0f6b2c; --ok-soft: rgba(15, 107, 44, .12);
    --info: #0550ae; --info-soft: rgba(5, 80, 174, .12);
    --warn: #9a4500; --warn-soft: rgba(191, 120, 0, .16);
    --err: #b4141f; --err-soft: rgba(180, 20, 31, .11);
    --pending: #7a4d00; --pending-soft: rgba(212, 167, 44, .22);
    --m-get: #0f6b2c; --m-post: #0550ae; --m-put: #9a4500; --m-patch: #6e36c9; --m-delete: #b4141f; --m-other: #424a53;
    --j-key: #0a3d91; --j-str: #0f6b2c; --j-num: #9a4500; --j-bool: #b4141f; --j-null: #556274;
    --shadow: 0 8px 24px rgba(140, 149, 159, .25);
  }
  [data-theme="dark"] {
    --bg: #0d1117; --panel: #161b22; --panel-2: #1c2128; --hover: #1f252e;
    --border: #2a313c; --border-strong: #3a424e;
    --text: #f0f6fc; --muted: #c0c8d2; --faint: #9aa4b0;
    --accent: #4c8dff; --accent-hover: #6aa1ff; --accent-soft: rgba(76, 141, 255, .15); --on-accent: #fff;
    --selected: #1f3b66; --selected-hover: #244573; --selected-bar: #6aa1ff;
    --pending-row: rgba(210, 153, 34, .13); --pending-row-hover: rgba(210, 153, 34, .2);
    --code-bg: #0d1117;
    --ok: #3fb950; --ok-soft: rgba(63, 185, 80, .15);
    --info: #58a6ff; --info-soft: rgba(88, 166, 255, .15);
    --warn: #e3a03c; --warn-soft: rgba(227, 160, 60, .16);
    --err: #f85149; --err-soft: rgba(248, 81, 73, .15);
    --pending: #d29922; --pending-soft: rgba(210, 153, 34, .18);
    --m-get: #3fb950; --m-post: #58a6ff; --m-put: #e3a03c; --m-patch: #bc8cff; --m-delete: #f85149; --m-other: #9198a1;
    --j-key: #79c0ff; --j-str: #7ee787; --j-num: #ffa657; --j-bool: #ff7b72; --j-null: #8b949e;
    --shadow: 0 8px 24px rgba(0, 0, 0, .5);
  }

  * { box-sizing: border-box; }
  html, body { height: 100%; }
  body {
    margin: 0; display: flex; flex-direction: column; overflow: hidden;
    font: 14.5px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
    background: var(--bg); color: var(--text);
    -webkit-font-smoothing: antialiased;
  }
  button { font: inherit; color: inherit; }
  .mono, pre, code { font-family: ui-monospace, SFMono-Regular, "SF Mono", Menlo, Consolas, "Liberation Mono", monospace; }
  svg { flex: none; }

  /* ---------- Top bar ---------- */
  .topbar {
    display: flex; align-items: center; gap: 14px; padding: 10px 16px;
    background: var(--panel); border-bottom: 1px solid var(--border);
  }
  .brand { display: flex; align-items: center; gap: 10px; font-weight: 700; font-size: 17px; }
  .brand-logo {
    width: 28px; height: 28px; border-radius: 7px; display: grid; place-items: center;
    background: var(--accent); color: var(--on-accent);
  }
  .conn {
    display: inline-flex; align-items: center; gap: 6px; padding: 3px 10px; border-radius: 999px;
    font-size: 13px; font-weight: 600; background: var(--panel-2); border: 1px solid var(--border); color: var(--muted);
  }
  .conn .dot { width: 7px; height: 7px; border-radius: 50%; background: var(--faint); }
  .conn.connected { color: var(--ok); }
  .conn.connected .dot { background: var(--ok); box-shadow: 0 0 0 3px var(--ok-soft); }
  .conn.connecting { color: var(--pending); }
  .conn.connecting .dot { background: var(--pending); animation: pulse 1s infinite; }
  .conn.disconnected { color: var(--err); }
  .conn.disconnected .dot { background: var(--err); }
  @keyframes pulse { 50% { opacity: .3; } }
  .spacer { flex: 1; }
  .count { color: var(--muted); font-size: 13.5px; font-weight: 500; }

  /* ---------- Buttons ---------- */
  .btn {
    display: inline-flex; align-items: center; gap: 6px; height: 34px; padding: 0 13px;
    border: 1px solid var(--border-strong); border-radius: 6px; background: var(--panel);
    cursor: pointer; font-size: 13.5px; font-weight: 600; white-space: nowrap;
    transition: background .12s, border-color .12s;
  }
  .btn:hover { background: var(--hover); }
  .btn-primary { background: var(--accent); border-color: var(--accent); color: var(--on-accent); }
  .btn-primary:hover { background: var(--accent-hover); border-color: var(--accent-hover); }
  .btn-danger { color: var(--err); }
  .btn-danger:hover { background: var(--err-soft); border-color: var(--err); }
  .btn-icon { width: 34px; padding: 0; justify-content: center; }
  .icon-btn {
    display: inline-flex; align-items: center; gap: 5px; height: 28px; padding: 0 8px;
    border: 1px solid transparent; border-radius: 5px; background: transparent; color: var(--muted);
    cursor: pointer; font-size: 12.5px; font-weight: 600; text-transform: none; letter-spacing: 0;
  }
  .icon-btn:hover { background: var(--hover); border-color: var(--border); color: var(--text); }
  .icon-btn.tiny { height: 24px; padding: 0 5px; }

  /* ---------- Filter popover ---------- */
  .fwrap { position: relative; }
  .btn.active-filters { border-color: var(--accent); color: var(--accent); background: var(--accent-soft); }
  .badge {
    min-width: 20px; height: 20px; padding: 0 6px; border-radius: 999px; display: inline-grid; place-items: center;
    background: var(--accent); color: var(--on-accent); font-size: 12px; font-weight: 700;
  }
  .badge[hidden] { display: none; }
  .fpanel {
    position: absolute; right: 0; top: calc(100% + 8px); z-index: 30; width: min(600px, calc(100vw - 24px));
    background: var(--panel); border: 1px solid var(--border-strong); border-radius: 10px; box-shadow: var(--shadow);
  }
  .fpanel[hidden] { display: none; }
  .fp-section { padding: 14px 16px; border-bottom: 1px solid var(--border); display: flex; flex-direction: column; gap: 10px; }
  .fp-label { font-size: 12px; font-weight: 700; color: var(--muted); text-transform: uppercase; letter-spacing: .04em; }
  .fp-hint { font-size: 12.5px; color: var(--faint); }
  .fp-foot { display: flex; justify-content: space-between; align-items: center; gap: 8px; padding: 12px 16px; background: var(--panel-2); border-radius: 0 0 10px 10px; }
  .field {
    display: flex; align-items: center; gap: 8px; height: 36px; padding: 0 9px; min-width: 0;
    border: 1px solid var(--border-strong); border-radius: 6px; background: var(--panel);
  }
  .field:focus-within { border-color: var(--accent); box-shadow: 0 0 0 3px var(--accent-soft); }
  .field-label {
    font-size: 12px; font-weight: 700; text-transform: uppercase; letter-spacing: .04em;
    padding: 2px 7px; border-radius: 4px;
  }
  .field-label.inc { color: var(--ok); background: var(--ok-soft); }
  .field-label.exc { color: var(--err); background: var(--err-soft); }
  .field input {
    flex: 1; min-width: 0; border: 0; outline: 0; background: transparent; color: var(--text); font: inherit;
  }
  .field input::placeholder { color: var(--faint); }
  .group { display: flex; align-items: center; gap: 6px; flex-wrap: wrap; }
  .group-label { font-size: 12px; font-weight: 700; color: var(--muted); text-transform: uppercase; letter-spacing: .04em; margin-right: 2px; }
  .chip {
    display: inline-flex; align-items: center; gap: 6px; height: 30px; padding: 0 12px;
    border: 1px solid var(--border-strong); border-radius: 999px; background: var(--panel);
    cursor: pointer; font-size: 13px; font-weight: 600; color: var(--muted);
  }
  .chip:hover { background: var(--hover); color: var(--text); }
  .chip.on { background: var(--accent-soft); border-color: var(--accent); color: var(--accent); }
  .chip-count { font-weight: 600; font-size: 12px; color: var(--faint); }
  .chip.on .chip-count { color: inherit; opacity: .8; }

  /* ---------- Layout ---------- */
  .main { flex: 1; display: flex; min-height: 0; }
  .list { width: 480px; min-width: 260px; max-width: 75%; display: flex; flex-direction: column; background: var(--panel); }
  .list-scroll { flex: 1; overflow-y: auto; position: relative; overflow-anchor: none; }
  .list-foot { padding: 6px 12px; border-top: 1px solid var(--border); font-size: 12px; color: var(--faint); }
  kbd {
    font: 11.5px ui-monospace, Menlo, monospace; padding: 1px 5px; border-radius: 4px;
    border: 1px solid var(--border-strong); background: var(--panel-2); color: var(--muted);
  }
  .resizer { width: 5px; flex: none; cursor: col-resize; border-left: 1px solid var(--border); background: transparent; }
  .resizer:hover, .resizer.dragging { background: var(--accent-soft); border-left-color: var(--accent); }
  .detail { flex: 1; min-width: 0; position: relative; overflow-y: auto; background: var(--bg); }

  /* ---------- List rows ---------- */
  .row {
    display: grid; grid-template-columns: 72px minmax(0, 1fr) auto; gap: 12px; align-items: center;
    padding: 10px 14px 10px 11px; border-bottom: 1px solid var(--border); border-left: 4px solid transparent;
    cursor: pointer;
  }
  .row:hover { background: var(--hover); }
  .row.pending { background: var(--pending-row); border-left-color: var(--pending); }
  .row.pending:hover { background: var(--pending-row-hover); }
  .row.selected, .row.selected:hover { background: var(--selected); border-left-color: var(--selected-bar); }
  .row.selected:hover { background: var(--selected-hover); }
  .row-main { min-width: 0; }
  .row-path { font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, monospace; font-size: 14px; font-weight: 700; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .row-meta { font-size: 12.5px; color: var(--faint); white-space: nowrap; overflow: hidden; text-overflow: ellipsis; margin-top: 2px; }
  .row-side { display: flex; flex-direction: column; align-items: flex-end; gap: 4px; }
  .dur { font-size: 12.5px; font-weight: 500; color: var(--muted); font-variant-numeric: tabular-nums; }
  .dur.slow { color: var(--warn); }

  .method {
    display: inline-block; text-align: center; min-width: 62px; padding: 2px 7px; border-radius: 5px;
    font: 700 12px/1.5 ui-monospace, SFMono-Regular, Menlo, monospace; letter-spacing: .02em;
    color: var(--mc); background: color-mix(in srgb, var(--mc) 14%, transparent);
  }
  .m-get { --mc: var(--m-get); } .m-post { --mc: var(--m-post); } .m-put { --mc: var(--m-put); }
  .m-patch { --mc: var(--m-patch); } .m-delete { --mc: var(--m-delete); } .m-other { --mc: var(--m-other); }
  .chip.on.m-get, .chip.on.m-post, .chip.on.m-put, .chip.on.m-patch, .chip.on.m-delete, .chip.on.m-other {
    color: var(--mc); border-color: var(--mc); background: color-mix(in srgb, var(--mc) 12%, transparent);
  }

  .status {
    display: inline-flex; align-items: center; gap: 5px; padding: 1px 8px; border-radius: 999px;
    font-size: 12.5px; font-weight: 700; font-variant-numeric: tabular-nums;
  }
  .s-ok { color: var(--ok); background: var(--ok-soft); }
  .s-redirect { color: var(--info); background: var(--info-soft); }
  .s-warn { color: var(--warn); background: var(--warn-soft); }
  .s-err { color: var(--err); background: var(--err-soft); }
  .s-pending { color: var(--pending); background: var(--pending-soft); }
  .t-ok { color: var(--ok); } .t-redirect { color: var(--info); } .t-warn { color: var(--warn); }
  .t-err { color: var(--err); } .t-pending { color: var(--pending); }

  /* ---------- Detail ---------- */
  .dh { padding: 14px 20px 12px; background: var(--panel); border-bottom: 1px solid var(--border); }
  .dh-top { display: flex; align-items: center; gap: 10px; min-width: 0; }
  .dh-url { flex: 1; min-width: 0; font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, monospace; font-size: 15.5px; font-weight: 700; color: var(--text); word-break: break-all; }
  .dh-bottom { display: flex; align-items: center; justify-content: space-between; gap: 12px; flex-wrap: wrap; margin-top: 10px; }
  .dh-meta { display: flex; align-items: center; gap: 14px; color: var(--muted); font-size: 13.5px; font-weight: 500; flex-wrap: wrap; }
  .meta-item { display: inline-flex; align-items: center; gap: 5px; }
  .dh-actions { display: flex; align-items: center; gap: 8px; flex-wrap: wrap; }
  .split { position: relative; display: inline-flex; }
  .split > .btn:first-child { border-top-right-radius: 0; border-bottom-right-radius: 0; }
  .split > .split-toggle { border-top-left-radius: 0; border-bottom-left-radius: 0; border-left: 1px solid rgba(255,255,255,.3); width: 28px; padding: 0; justify-content: center; }
  .menu {
    position: absolute; right: 0; top: calc(100% + 6px); z-index: 20; min-width: 210px; padding: 6px;
    background: var(--panel); border: 1px solid var(--border-strong); border-radius: 8px; box-shadow: var(--shadow);
  }
  .menu[hidden] { display: none; }
  .menu-title { font-size: 12px; font-weight: 600; text-transform: uppercase; letter-spacing: .04em; color: var(--muted); padding: 6px 8px 4px; }
  .menu-item { display: flex; align-items: center; gap: 8px; padding: 6px 8px; border-radius: 5px; cursor: pointer; }
  .menu-item:hover { background: var(--hover); }
  .menu-item input { accent-color: var(--accent); margin: 0; }
  .menu-sep { height: 1px; background: var(--border); margin: 6px 2px; }
  .menu-links { display: flex; gap: 4px; padding: 0 2px; }

  .tabs { position: sticky; top: 0; z-index: 10; display: flex; align-items: center; gap: 2px; padding: 0 16px; background: var(--panel); border-bottom: 1px solid var(--border); }
  .tab {
    display: inline-flex; align-items: center; gap: 8px; padding: 12px 16px; margin-bottom: -1px; font-size: 14.5px;
    border: 0; border-bottom: 2px solid transparent; background: none; cursor: pointer;
    font-weight: 600; color: var(--muted);
  }
  .tab:hover { color: var(--text); }
  .tabs-actions { margin-left: auto; padding: 6px 0; display: flex; align-items: center; }
  .tab.active { color: var(--text); border-bottom-color: var(--accent); }
  .tab .status { font-size: 11.5px; padding: 0 6px; }
  .tab-count { font-size: 12px; font-weight: 700; color: var(--muted); background: var(--panel-2); border: 1px solid var(--border); border-radius: 999px; padding: 0 7px; }
  .detail-body { padding: 16px 20px 28px; }

  .card { background: var(--panel); border: 1px solid var(--border); border-radius: 8px; margin-bottom: 14px; overflow: hidden; }
  .card-h {
    display: flex; align-items: center; justify-content: space-between; gap: 8px; min-height: 40px; padding: 4px 8px 4px 14px;
    background: var(--panel-2); border-bottom: 1px solid var(--border);
    font-size: 12.5px; font-weight: 700; text-transform: uppercase; letter-spacing: .04em; color: var(--muted);
  }
  .card-count { font-weight: 500; color: var(--faint); margin-left: 4px; }
  .card-actions { display: flex; gap: 2px; }
  pre.code {
    margin: 0; padding: 14px 16px; background: var(--code-bg); color: var(--text);
    font-size: 14px; line-height: 1.6; white-space: pre-wrap; word-break: break-word; tab-size: 2;
  }
  .j-key { color: var(--j-key); } .j-str { color: var(--j-str); } .j-num { color: var(--j-num); }
  .j-bool { color: var(--j-bool); } .j-null { color: var(--j-null); font-style: italic; }
  .none { padding: 16px; color: var(--faint); font-style: italic; display: flex; align-items: center; gap: 8px; }
  table.kv { width: 100%; border-collapse: collapse; font-size: 14px; }
  table.kv td { padding: 9px 16px; border-top: 1px solid var(--border); vertical-align: top; word-break: break-all; font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, monospace; }
  table.kv tr:first-child td { border-top: 0; }
  table.kv td.k { width: 32%; color: var(--muted); font-weight: 600; }


  .empty { min-height: 100%; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 6px; padding: 40px 20px; text-align: center; color: var(--muted); }
  .empty-icon { width: 44px; height: 44px; border-radius: 12px; display: grid; place-items: center; background: var(--panel-2); border: 1px solid var(--border); color: var(--faint); margin-bottom: 6px; }
  .empty-title { font-weight: 700; color: var(--text); font-size: 16px; }
  .empty-sub { font-size: 14px; max-width: 360px; }

  .spinner { width: 14px; height: 14px; border-radius: 50%; border: 2px solid var(--pending-soft); border-top-color: var(--pending); animation: spin .8s linear infinite; }
  @keyframes spin { to { transform: rotate(360deg); } }

  .toast {
    position: fixed; left: 50%; bottom: 24px; transform: translate(-50%, 20px); opacity: 0; pointer-events: none;
    display: flex; align-items: center; gap: 8px; padding: 9px 14px; border-radius: 8px;
    background: var(--text); color: var(--bg); font-weight: 500; box-shadow: var(--shadow);
    transition: opacity .18s, transform .18s; z-index: 50;
  }
  .toast.show { opacity: 1; transform: translate(-50%, 0); }

  ::-webkit-scrollbar { width: 10px; height: 10px; }
  ::-webkit-scrollbar-thumb { background: var(--border-strong); border-radius: 10px; border: 2px solid transparent; background-clip: content-box; }
  ::-webkit-scrollbar-track { background: transparent; }

  @media (max-width: 760px) {
    .main { flex-direction: column; }
    .list { width: 100% !important; max-width: none; height: 42%; flex: none; border-bottom: 1px solid var(--border); }
    .resizer { display: none; }
    .field { min-width: 0; flex: 1 1 100%; }
  }
</style>
</head>
<body>

<header class="topbar">
  <div class="brand">
    <div class="brand-logo"><span data-icon="pulse" data-size="16"></span></div>
    HTTP Logger
  </div>
  <span id="conn" class="conn connecting"><span class="dot"></span><span id="connText">Connecting…</span></span>
  <div class="spacer"></div>
  <span id="count" class="count"></span>
  <div class="fwrap">
    <button id="filterBtn" class="btn" title="Filter requests (/)"><span data-icon="filter"></span>Filters<span id="filterBadge" class="badge" hidden></span><span data-icon="chevron"></span></button>
    <div id="filterPanel" class="fpanel" hidden>
      <div class="fp-section">
        <div class="fp-label">URL contains</div>
        <label class="field" title="Show only requests whose URL contains any of these (comma separated)">
          <span class="field-label inc">Include</span>
          <input id="incInput" type="search" placeholder="e.g. /orders, auth" autocomplete="off" spellcheck="false">
        </label>
        <label class="field" title="Hide requests whose URL contains any of these (comma separated)">
          <span class="field-label exc">Exclude</span>
          <input id="excInput" type="search" placeholder="e.g. context, /heartbeat" autocomplete="off" spellcheck="false">
        </label>
        <div class="fp-hint">Separate multiple values with commas. Use Exclude to hide noisy, repeated calls.</div>
      </div>
      <div class="fp-section"><div class="fp-label">Method</div><div class="group" id="methodChips"></div></div>
      <div class="fp-section"><div class="fp-label">Status</div><div class="group" id="statusChips"></div></div>
      <div class="fp-foot">
        <button id="resetBtn" class="btn" title="Reset all filters"><span data-icon="reset"></span>Reset filters</button>
        <button id="filterDone" class="btn btn-primary">Done</button>
      </div>
    </div>
  </div>
  <button id="themeBtn" class="btn btn-icon" title="Toggle theme"></button>
  <button id="clearBtn" class="btn btn-danger" title="Clear all logs"><span data-icon="trash"></span>Clear</button>
</header>

<div class="main">
  <aside class="list" id="listPane">
    <div class="list-scroll" id="list"></div>
    <div class="list-foot"><kbd>/</kbd> filters &nbsp; <kbd>↑</kbd> <kbd>↓</kbd> navigate &nbsp; <kbd>Esc</kbd> close popup</div>
  </aside>
  <div class="resizer" id="resizer"></div>
  <main class="detail" id="detail"></main>
</div>

<div class="toast" id="toast"><span data-icon="check"></span><span id="toastText"></span></div>

<script>
(function () {
  'use strict';

  // ---------- Storage ----------
  var store = {
    get: function (k, d) { try { var v = localStorage.getItem('hl.' + k); return v === null ? d : JSON.parse(v); } catch (e) { return d; } },
    set: function (k, v) { try { localStorage.setItem('hl.' + k, JSON.stringify(v)); } catch (e) {} }
  };

  // ---------- State ----------
  var logs = /*__HTTP_LOGGER_LOGS__*/[];
  var FIELDS = [['url', 'URL'], ['header', 'Headers'], ['request', 'Request'], ['status', 'Status'], ['duration', 'Duration'], ['response', 'Response']];
  var LABELS = {}; FIELDS.forEach(function (f) { LABELS[f[0]] = f[1]; });
  var BASE_METHODS = ['GET', 'POST', 'PUT', 'PATCH', 'DELETE'];
  var STATUS_GROUPS = [['pending', 'Pending'], ['2xx', '2xx'], ['3xx', '3xx'], ['4xx', '4xx'], ['5xx', '5xx / Error']];
  var defaultCopy = { url: true, header: true, request: true, status: true, duration: true, response: true };

  var state = {
    selectedId: null,
    tab: store.get('tab', 'response'),
    methods: new Set(store.get('methods', [])),
    statuses: new Set(store.get('statuses', [])),
    include: store.get('include', ''),
    exclude: store.get('exclude', ''),
    copyFields: Object.assign({}, defaultCopy, store.get('copyFields', {})),
    theme: store.get('theme', 'light')
  };

  // ---------- Icons ----------
  var ICONS = {
    copy: '<rect x="9" y="9" width="13" height="13" rx="2"/><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"/>',
    sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.93 4.93l1.41 1.41M17.66 17.66l1.41 1.41M2 12h2M20 12h2M6.34 17.66l-1.41 1.41M19.07 4.93l-1.41 1.41"/>',
    moon: '<path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/>',
    trash: '<path d="M3 6h18M8 6V4h8v2M19 6l-1 14H6L5 6M10 11v6M14 11v6"/>',
    chevron: '<path d="M6 9l6 6 6-6"/>',
    eyeOff: '<path d="M17.94 17.94A10.07 10.07 0 0 1 12 20c-7 0-11-8-11-8a18.45 18.45 0 0 1 5.06-5.94M9.9 4.24A9.12 9.12 0 0 1 12 4c7 0 11 8 11 8a18.5 18.5 0 0 1-2.16 3.19M14.12 14.12a3 3 0 1 1-4.24-4.24M1 1l22 22"/>',
    eye: '<path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/>',
    clock: '<circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/>',
    cal: '<rect x="3" y="4" width="18" height="18" rx="2"/><path d="M16 2v4M8 2v4M3 10h18"/>',
    check: '<path d="M20 6L9 17l-5-5"/>',
    reset: '<path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5"/>',
    pulse: '<path d="M22 12h-4l-3 9L9 3l-3 9H2"/>',
    inbox: '<path d="M22 12h-6l-2 3h-4l-2-3H2"/><path d="M5.45 5.11L2 12v6a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2v-6l-3.45-6.89A2 2 0 0 0 16.76 4H7.24a2 2 0 0 0-1.79 1.11z"/>',
    filter: '<path d="M22 3H2l8 9.46V19l4 2v-8.54L22 3z"/>',
    pointer: '<path d="M3 3l7.07 16.97 2.51-7.39 7.39-2.51L3 3z"/>'
  };
  function icon(name, size) {
    size = size || 14;
    return '<svg viewBox="0 0 24 24" width="' + size + '" height="' + size + '" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + (ICONS[name] || '') + '</svg>';
  }

  // ---------- Helpers ----------
  function $(id) { return document.getElementById(id); }
  function esc(s) {
    return String(s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; });
  }
  function escCode(s) { return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;'); }
  function idOf(l) { return String(l.id); }
  function methodOf(l) { return String(l.method || '').toUpperCase(); }
  function methodClass(m) {
    var base = m.split('_')[0].toLowerCase();
    return ['get', 'post', 'put', 'patch', 'delete'].indexOf(base) !== -1 ? 'm-' + base : 'm-other';
  }
  function isPending(l) { return l.status === 'pending' || l.status === null || l.status === undefined; }
  function statusClass(l) {
    if (isPending(l)) return 'pending';
    var s = Number(l.status);
    if (s >= 200 && s < 300) return 'ok';
    if (s >= 300 && s < 400) return 'redirect';
    if (s >= 400 && s < 500) return 'warn';
    return 'err';
  }
  function statusGroup(l) {
    return { pending: 'pending', ok: '2xx', redirect: '3xx', warn: '4xx', err: '5xx' }[statusClass(l)];
  }
  var REASONS = {
    200: 'OK', 201: 'Created', 202: 'Accepted', 204: 'No Content', 301: 'Moved Permanently', 302: 'Found', 304: 'Not Modified',
    400: 'Bad Request', 401: 'Unauthorized', 403: 'Forbidden', 404: 'Not Found', 405: 'Method Not Allowed', 408: 'Request Timeout',
    409: 'Conflict', 413: 'Payload Too Large', 415: 'Unsupported Media Type', 422: 'Unprocessable Entity', 429: 'Too Many Requests',
    500: 'Internal Server Error', 502: 'Bad Gateway', 503: 'Service Unavailable', 504: 'Gateway Timeout'
  };
  function statusText(l) {
    if (isPending(l)) return 'Pending';
    var r = REASONS[Number(l.status)];
    return r ? l.status + ' ' + r : String(l.status);
  }
  function hasDuration(l) { return typeof l.duration === 'number'; }
  function fmtDur(l) {
    if (!hasDuration(l)) return 'Pending';
    return l.duration >= 1000 ? (l.duration / 1000).toFixed(2) + ' s' : l.duration + ' ms';
  }
  function pad(n, w) { n = String(n); while (n.length < (w || 2)) n = '0' + n; return n; }
  function fmtTime(id) {
    var d = new Date(Number(id));
    if (isNaN(d.getTime())) return '';
    return pad(d.getHours()) + ':' + pad(d.getMinutes()) + ':' + pad(d.getSeconds()) + '.' + pad(d.getMilliseconds(), 3);
  }
  function fmtDateTime(id) {
    var d = new Date(Number(id));
    if (isNaN(d.getTime())) return '';
    return d.toLocaleDateString(undefined, { day: 'numeric', month: 'short', year: 'numeric' }) + ', ' + fmtTime(id);
  }
  function parseUrl(u) {
    try { var x = new URL(u); return { host: x.host, path: x.pathname + x.search, pathname: x.pathname, params: Array.from(x.searchParams.entries()) }; }
    catch (e) { return { host: '', path: u || '', pathname: (u || '').split('?')[0], params: [] }; }
  }
  function hasValue(v) {
    if (v === undefined || v === null || v === '') return false;
    if (typeof v === 'object' && !Array.isArray(v) && Object.keys(v).length === 0) return false;
    return true;
  }
  function pretty(v) {
    if (v === undefined || v === null) return '';
    if (typeof v === 'string') return v;
    try { return JSON.stringify(v, null, 2); } catch (e) { return String(v); }
  }
  function terms(s) { return String(s || '').split(',').map(function (t) { return t.trim().toLowerCase(); }).filter(Boolean); }

  function highlight(v) {
    if (typeof v === 'string') return escCode(v);
    var json = escCode(pretty(v));
    return json.replace(/("(?:\\u[a-fA-F0-9]{4}|\\[^u]|[^\\"])*")(\s*:)?|\b(?:true|false)\b|\bnull\b|-?\b\d+(?:\.\d+)?(?:[eE][+-]?\d+)?\b/g, function (m, str, colon) {
      if (str) return colon ? '<span class="j-key">' + str + '</span>' + colon : '<span class="j-str">' + str + '</span>';
      if (m === 'true' || m === 'false') return '<span class="j-bool">' + m + '</span>';
      if (m === 'null') return '<span class="j-null">' + m + '</span>';
      return '<span class="j-num">' + m + '</span>';
    });
  }

  // ---------- Filtering ----------
  function matches(l) {
    if (state.methods.size && !state.methods.has(methodOf(l))) return false;
    if (state.statuses.size && !state.statuses.has(statusGroup(l))) return false;
    var url = String(l.url || '').toLowerCase();
    var inc = terms(state.include), exc = terms(state.exclude);
    if (inc.length && !inc.some(function (t) { return url.indexOf(t) !== -1; })) return false;
    if (exc.some(function (t) { return url.indexOf(t) !== -1; })) return false;
    return true;
  }
  function visibleLogs() { return logs.filter(matches); }
  function selectedLog() {
    if (state.selectedId === null) return null;
    for (var i = 0; i < logs.length; i++) if (idOf(logs[i]) === state.selectedId) return logs[i];
    return null;
  }

  // ---------- Rendering ----------
  function chip(val, label, on, count, cls) {
    return '<button class="chip ' + (on ? 'on ' : '') + (cls || '') + '" data-val="' + esc(val) + '">' + esc(label) +
      (count !== null ? '<span class="chip-count">' + count + '</span>' : '') + '</button>';
  }

  function renderChips() {
    var mCount = {}, sCount = {};
    logs.forEach(function (l) {
      var m = methodOf(l); mCount[m] = (mCount[m] || 0) + 1;
      var g = statusGroup(l); sCount[g] = (sCount[g] || 0) + 1;
    });
    var methods = BASE_METHODS.slice();
    Object.keys(mCount).concat(Array.from(state.methods)).forEach(function (m) { if (m && methods.indexOf(m) === -1) methods.push(m); });

    $('methodChips').innerHTML = chip('*', 'All', state.methods.size === 0, logs.length) +
      methods.map(function (m) { return chip(m, m, state.methods.has(m), mCount[m] || 0, methodClass(m)); }).join('');
    $('statusChips').innerHTML = chip('*', 'All', state.statuses.size === 0, null) +
      STATUS_GROUPS.map(function (g) { return chip(g[0], g[1], state.statuses.has(g[0]), sCount[g[0]] || 0); }).join('');
  }

  function rowHtml(l) {
    var u = parseUrl(l.url), m = methodOf(l), id = idOf(l);
    return '<div class="row' + (isPending(l) ? ' pending' : '') + (id === state.selectedId ? ' selected' : '') + '" data-id="' + esc(id) + '">' +
      '<span class="method ' + methodClass(m) + '">' + esc(m || '?') + '</span>' +
      '<div class="row-main"><div class="row-path" title="' + esc(l.url || '') + '">' + esc(u.path || l.url || '') + '</div>' +
      (u.host ? '<div class="row-meta">' + esc(u.host) + '</div>' : '') + '</div>' +
      '<div class="row-side"><span class="status s-' + statusClass(l) + '">' + (isPending(l) ? 'Pending' : esc(l.status)) + '</span>' +
      '<span class="dur' + (hasDuration(l) && l.duration >= 1000 ? ' slow' : '') + '">' + (hasDuration(l) ? fmtDur(l) : '…') + '</span></div>' +
      '</div>';
  }

  function emptyState(iconName, title, sub) {
    return '<div class="empty"><div class="empty-icon">' + icon(iconName, 20) + '</div><div class="empty-title">' + title + '</div><div class="empty-sub">' + sub + '</div></div>';
  }

  function renderFilterButton() {
    var parts = [];
    if (state.methods.size) parts.push('Method: ' + Array.from(state.methods).join(', '));
    if (state.statuses.size) parts.push('Status: ' + Array.from(state.statuses).join(', '));
    if (terms(state.include).length) parts.push('Include: ' + terms(state.include).join(', '));
    if (terms(state.exclude).length) parts.push('Exclude: ' + terms(state.exclude).join(', '));
    var badge = $('filterBadge');
    badge.hidden = !parts.length;
    badge.textContent = parts.length;
    $('filterBtn').classList.toggle('active-filters', parts.length > 0);
    $('filterBtn').title = parts.length ? 'Active filters:\n' + parts.join('\n') : 'Filter requests (/)';
  }

  function renderList() {
    renderFilterButton();
    var vis = visibleLogs();
    $('count').textContent = vis.length === logs.length
      ? logs.length + (logs.length === 1 ? ' request' : ' requests')
      : vis.length + ' of ' + logs.length + ' requests';
    if (!logs.length) {
      $('list').innerHTML = emptyState('inbox', 'Waiting for requests', 'Requests logged by your app appear here in real time.');
    } else if (!vis.length) {
      $('list').innerHTML = emptyState('filter', 'No matching requests', 'Nothing matches the current filters. Adjust them or reset.');
    } else {
      // If the user has scrolled down, keep the rows they are looking at in
      // place when new requests are added above. At the very top, new
      // requests simply appear (the list behaves as before).
      var box = $('list'), anchor = null, anchorOffset = 0;
      if (box.scrollTop > 2) {
        var rowsBefore = box.querySelectorAll('.row');
        for (var i = 0; i < rowsBefore.length; i++) {
          if (rowsBefore[i].offsetTop + rowsBefore[i].offsetHeight > box.scrollTop) {
            anchor = rowsBefore[i].getAttribute('data-id');
            anchorOffset = rowsBefore[i].offsetTop - box.scrollTop;
            break;
          }
        }
      }
      box.innerHTML = vis.map(rowHtml).join('');
      if (anchor !== null) {
        var again = box.querySelector('.row[data-id="' + anchor.replace(/"/g, '') + '"]');
        if (again) box.scrollTop = again.offsetTop - anchorOffset;
      }
    }
  }

  function card(title, copyKey, body, count) {
    return '<section class="card"><header class="card-h"><span>' + title +
      (count ? '<span class="card-count">' + count + '</span>' : '') + '</span>' +
      (copyKey ? '<div class="card-actions"><button class="icon-btn" data-copy="' + copyKey + '" title="Copy ' + esc(LABELS[copyKey] || title) + '">' + icon('copy') + '<span>Copy</span></button></div>' : '') +
      '</header>' + body + '</section>';
  }
  function kvTable(entries) {
    return '<table class="kv">' + entries.map(function (e) {
      var v = typeof e[1] === 'string' ? e[1] : JSON.stringify(e[1]);
      return '<tr><td class="k">' + esc(e[0]) + '</td><td>' + esc(v) + '</td></tr>';
    }).join('') + '</table>';
  }
  function codeBlock(v) { return '<pre class="code">' + highlight(v) + '</pre>'; }
  function none(text, spinner) { return '<div class="none">' + (spinner ? '<span class="spinner"></span>' : '') + text + '</div>'; }

  function headerEntries(l) { return l.header && typeof l.header === 'object' ? Object.entries(l.header) : []; }

  function headersTab(l) {
    var headers = headerEntries(l);
    return card('URL', 'url', '<pre class="code">' + escCode(l.url || '') + '</pre>') +
      card('Request headers', headers.length ? 'header' : null, headers.length ? kvTable(headers) : none('No headers'), headers.length);
  }

  function requestTab(l) {
    var u = parseUrl(l.url);
    var h = '';
    if (u.params.length) h += card('Query parameters', null, kvTable(u.params), u.params.length);
    h += card('Body', hasValue(l.request) ? 'request' : null, hasValue(l.request) ? codeBlock(l.request) : none('No request body'));
    return h;
  }

  function responseTab(l) {
    var pending = isPending(l);
    var h = '';
    if (pending) h += card('Body', null, none('Waiting for response…', true));
    else h += card('Body', hasValue(l.response) ? 'response' : null, hasValue(l.response) ? codeBlock(l.response) : none('Empty response'));
    return h;
  }

  function renderDetail() {
    var pane = $('detail');
    var l = selectedLog();
    if (!l) {
      pane.innerHTML = emptyState('pointer', 'No request selected', 'Select a request from the list to inspect its request and response.');
      pane.removeAttribute('data-shown-id');
      return;
    }
    var sameLog = pane.getAttribute('data-shown-id') === idOf(l);
    var sameTab = sameLog && pane.getAttribute('data-shown-tab') === state.tab;
    var scrollTop = pane.scrollTop;
    var menuOpen = $('copyMenu') && !$('copyMenu').hidden && pane.getAttribute('data-shown-id') === idOf(l);
    var m = methodOf(l), sc = statusClass(l);

    pane.innerHTML =
      '<div class="dh">' +
        '<div class="dh-top">' +
          '<span class="method ' + methodClass(m) + '">' + esc(m || '?') + '</span>' +
          '<div class="dh-url">' + esc(l.url || '') + '</div>' +
          '<button class="icon-btn" data-copy="url" title="Copy URL">' + icon('copy') + '<span>Copy URL</span></button>' +
        '</div>' +
        '<div class="dh-bottom">' +
          '<div class="dh-meta">' +
            '<span class="status s-' + sc + '">' + esc(statusText(l)) + '</span>' +
            '<span class="meta-item">' + icon('clock', 13) + fmtDur(l) + '</span>' +
            '<span class="meta-item">' + icon('cal', 13) + fmtDateTime(l.id) + '</span>' +
          '</div>' +
          '<div class="dh-actions">' +
            (isHidden(l)
              ? '<button class="btn" data-action="show" title="Remove the Exclude filters that hide this endpoint">' + icon('eye') + 'Show endpoint</button>'
              : '<button class="btn" data-action="hide" title="Add this endpoint to the Exclude filter">' + icon('eyeOff') + 'Hide endpoint</button>') +
          '</div>' +
        '</div>' +
      '</div>' +
      '<div class="tabs" role="tablist">' +
        '<button class="tab' + (state.tab === 'headers' ? ' active' : '') + '" data-tab="headers" role="tab">Headers <span class="tab-count">' + headerEntries(l).length + '</span></button>' +
        '<button class="tab' + (state.tab === 'request' ? ' active' : '') + '" data-tab="request" role="tab">Request</button>' +
        '<button class="tab' + (state.tab === 'response' ? ' active' : '') + '" data-tab="response" role="tab">Response <span class="status s-' + sc + '">' + (isPending(l) ? '…' : esc(l.status)) + '</span></button>' +
        '<div class="tabs-actions">' +
          '<div class="split">' +
            '<button class="btn btn-primary" data-copy="all" title="Copy the selected fields">' + icon('copy') + 'Copy all</button>' +
            '<button class="btn btn-primary split-toggle" data-action="copy-menu" title="Choose what Copy all includes">' + icon('chevron') + '</button>' +
            '<div class="menu" id="copyMenu"' + (menuOpen ? '' : ' hidden') + '>' +
              '<div class="menu-title">Copy all includes</div>' +
              FIELDS.map(function (f) {
                return '<label class="menu-item"><input type="checkbox" data-field="' + f[0] + '"' + (state.copyFields[f[0]] ? ' checked' : '') + '>' + f[1] + '</label>';
              }).join('') +
              '<div class="menu-sep"></div>' +
              '<div class="menu-links"><button class="icon-btn" data-action="fields-all">Select all</button><button class="icon-btn" data-action="fields-none">Clear</button></div>' +
            '</div>' +
          '</div>' +
        '</div>' +
      '</div>' +
      '<div class="detail-body" id="detailBody">' + (state.tab === 'headers' ? headersTab(l) : state.tab === 'request' ? requestTab(l) : responseTab(l)) + '</div>';

    pane.setAttribute('data-shown-id', idOf(l));
    pane.setAttribute('data-shown-tab', state.tab);
    // Same request & tab (live update): keep position. New tab: keep the tabs
    // pinned where they were. New request: start from the top.
    if (sameTab) pane.scrollTop = scrollTop;
    else if (sameLog) pane.scrollTop = Math.min(scrollTop, pane.querySelector('.tabs').offsetTop);
    else pane.scrollTop = 0;
  }

  var listQueued = false, detailQueued = false;
  function scheduleRender(withDetail) {
    if (withDetail) detailQueued = true;
    if (listQueued) return;
    listQueued = true;
    requestAnimationFrame(function () {
      listQueued = false;
      renderChips();
      renderList();
      if (detailQueued) { detailQueued = false; renderDetail(); }
    });
  }

  function select(id, scroll) {
    state.selectedId = id === null ? null : String(id);
    var rows = $('list').querySelectorAll('.row');
    for (var i = 0; i < rows.length; i++) rows[i].classList.toggle('selected', rows[i].getAttribute('data-id') === state.selectedId);
    renderDetail();
    if (scroll) { var el = $('list').querySelector('.row.selected'); if (el) el.scrollIntoView({ block: 'nearest' }); }
  }

  // ---------- Copy ----------
  function fieldText(k, l) {
    switch (k) {
      case 'url': return l.url || '';
      case 'header': return pretty(l.header || {});
      case 'request': return pretty(l.request);
      case 'status': return isPending(l) ? 'pending' : String(l.status);
      case 'duration': return fmtDur(l);
      case 'response': return pretty(l.response);
    }
    return '';
  }
  function allText(l) {
    return FIELDS.filter(function (f) { return state.copyFields[f[0]]; }).map(function (f) {
      var k = f[0], v = fieldText(k, l);
      if (k === 'url' || k === 'status' || k === 'duration') return f[1] + ': ' + v;
      if (k === 'request' && !hasValue(l.request)) return null;
      return f[1] + ':\n' + (v || '(empty)');
    }).filter(function (x) { return x !== null; }).join('\n\n');
  }
  function copyText(text, label) {
    function done() { toast((label || 'Text') + ' copied to clipboard'); }
    function fallback() {
      var ta = document.createElement('textarea');
      ta.value = text; ta.setAttribute('readonly', '');
      ta.style.position = 'fixed'; ta.style.top = '-1000px'; ta.style.opacity = '0';
      document.body.appendChild(ta); ta.select();
      var ok = false;
      try { ok = document.execCommand('copy'); } catch (e) {}
      document.body.removeChild(ta);
      if (ok) done(); else toast('Copy failed: your browser blocked clipboard access');
    }
    if (navigator.clipboard && window.isSecureContext) navigator.clipboard.writeText(text).then(done, fallback);
    else fallback();
  }

  var toastTimer;
  function toast(msg) {
    $('toastText').textContent = msg;
    $('toast').classList.add('show');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(function () { $('toast').classList.remove('show'); }, 1800);
  }

  // ---------- Filters ----------
  function saveFilters() {
    store.set('methods', Array.from(state.methods));
    store.set('statuses', Array.from(state.statuses));
    store.set('include', state.include);
    store.set('exclude', state.exclude);
  }
  function toggleChip(set, val) {
    if (val === '*') set.clear();
    else if (set.has(val)) set.delete(val);
    else set.add(val);
    saveFilters();
    scheduleRender();
  }
  $('methodChips').addEventListener('click', function (e) {
    var c = e.target.closest('.chip'); if (c) toggleChip(state.methods, c.getAttribute('data-val'));
  });
  $('statusChips').addEventListener('click', function (e) {
    var c = e.target.closest('.chip'); if (c) toggleChip(state.statuses, c.getAttribute('data-val'));
  });
  $('incInput').value = state.include;
  $('excInput').value = state.exclude;
  $('incInput').addEventListener('input', function () { state.include = this.value; saveFilters(); scheduleRender(); });
  $('excInput').addEventListener('input', function () { state.exclude = this.value; saveFilters(); scheduleRender(true); });
  $('resetBtn').addEventListener('click', function () {
    state.methods.clear(); state.statuses.clear(); state.include = ''; state.exclude = '';
    $('incInput').value = ''; $('excInput').value = '';
    saveFilters(); scheduleRender(true);
  });

  function setFilterPanel(open, focus) {
    $('filterPanel').hidden = !open;
    if (open && focus) $('incInput').focus();
  }
  $('filterBtn').addEventListener('click', function () { setFilterPanel($('filterPanel').hidden); });
  $('filterDone').addEventListener('click', function () { setFilterPanel(false); });

  function excludeTermsMatching(l) {
    var url = String(l.url || '').toLowerCase();
    return terms(state.exclude).filter(function (t) { return url.indexOf(t) !== -1; });
  }
  function isHidden(l) { return excludeTermsMatching(l).length > 0; }
  function showEndpoint(l) {
    var remove = excludeTermsMatching(l);
    state.exclude = state.exclude.split(',').map(function (t) { return t.trim(); })
      .filter(function (t) { return t && remove.indexOf(t.toLowerCase()) === -1; }).join(', ');
    $('excInput').value = state.exclude;
    saveFilters();
    scheduleRender(true);
    toast('Showing requests matching ' + remove.join(', '));
  }

  function hideEndpoint(l) {
    var path = parseUrl(l.url).pathname || l.url || '';
    if (!path || path === '/') { toast('This URL has no path to exclude'); return; }
    var current = terms(state.exclude);
    if (current.indexOf(path.toLowerCase()) === -1) {
      state.exclude = state.exclude.trim() ? state.exclude.replace(/[,\s]+$/, '') + ', ' + path : path;
      $('excInput').value = state.exclude;
      saveFilters();
    }
    scheduleRender(true);
    toast('Hiding requests matching ' + path);
  }

  // ---------- Events ----------
  $('list').addEventListener('click', function (e) {
    var row = e.target.closest('.row'); if (row) select(row.getAttribute('data-id'));
  });

  $('detail').addEventListener('click', function (e) {
    var l = selectedLog(); if (!l) return;
    var c = e.target.closest('[data-copy]');
    if (c) {
      var k = c.getAttribute('data-copy');
      if (k === 'all') {
        if (!FIELDS.some(function (f) { return state.copyFields[f[0]]; })) { toast('Choose at least one field to copy'); return; }
        copyText(allText(l), 'Request details');
      } else copyText(fieldText(k, l), LABELS[k]);
      return;
    }
    var t = e.target.closest('[data-tab]');
    if (t) { state.tab = t.getAttribute('data-tab'); store.set('tab', state.tab); renderDetail(); return; }
    var a = e.target.closest('[data-action]');
    if (a) {
      var action = a.getAttribute('data-action');
      if (action === 'copy-menu') { $('copyMenu').hidden = !$('copyMenu').hidden; }
      else if (action === 'hide') hideEndpoint(l);
      else if (action === 'show') showEndpoint(l);
      else if (action === 'fields-all' || action === 'fields-none') {
        FIELDS.forEach(function (f) { state.copyFields[f[0]] = action === 'fields-all'; });
        store.set('copyFields', state.copyFields);
        var boxes = $('copyMenu').querySelectorAll('input[data-field]');
        for (var i = 0; i < boxes.length; i++) boxes[i].checked = action === 'fields-all';
      }
    }
  });
  $('detail').addEventListener('change', function (e) {
    var f = e.target.getAttribute && e.target.getAttribute('data-field');
    if (f) { state.copyFields[f] = e.target.checked; store.set('copyFields', state.copyFields); }
  });
  document.addEventListener('click', function (e) {
    if (!e.target.isConnected) return; // element was re-rendered by this click
    var menu = $('copyMenu');
    if (menu && !menu.hidden && !e.target.closest('.split')) menu.hidden = true;
    if (!$('filterPanel').hidden && !e.target.closest('.fwrap')) setFilterPanel(false);
  });

  document.addEventListener('keydown', function (e) {
    var tag = (e.target.tagName || '').toLowerCase();
    var typing = tag === 'input' || tag === 'textarea';
    if (e.key === 'Escape') {
      var menu = $('copyMenu'); if (menu) menu.hidden = true;
      setFilterPanel(false);
      if (typing) e.target.blur();
      return;
    }
    if (typing || e.metaKey || e.ctrlKey || e.altKey) return;
    if (e.key === '/') { e.preventDefault(); setFilterPanel(true, true); return; }
    var down = e.key === 'ArrowDown' || e.key === 'j', up = e.key === 'ArrowUp' || e.key === 'k';
    if (down || up) {
      var vis = visibleLogs(); if (!vis.length) return;
      e.preventDefault();
      var i = -1;
      for (var n = 0; n < vis.length; n++) if (idOf(vis[n]) === state.selectedId) { i = n; break; }
      i = i === -1 ? 0 : (down ? Math.min(vis.length - 1, i + 1) : Math.max(0, i - 1));
      select(idOf(vis[i]), true);
    }
  });

  // ---------- Theme ----------
  var darkQuery = window.matchMedia ? matchMedia('(prefers-color-scheme: dark)') : null;
  function effectiveTheme() { return state.theme === 'system' ? (darkQuery && darkQuery.matches ? 'dark' : 'light') : state.theme; }
  function applyTheme() {
    var t = effectiveTheme();
    document.documentElement.setAttribute('data-theme', t);
    $('themeBtn').innerHTML = icon(t === 'dark' ? 'sun' : 'moon', 15);
    $('themeBtn').title = t === 'dark' ? 'Switch to light mode' : 'Switch to dark mode';
  }
  $('themeBtn').addEventListener('click', function () {
    state.theme = effectiveTheme() === 'dark' ? 'light' : 'dark';
    store.set('theme', state.theme);
    applyTheme();
  });
  if (darkQuery) {
    var onSystemChange = function () { if (state.theme === 'system') applyTheme(); };
    if (darkQuery.addEventListener) darkQuery.addEventListener('change', onSystemChange);
    else if (darkQuery.addListener) darkQuery.addListener(onSystemChange);
  }

  // ---------- Resizer ----------
  (function () {
    var pane = $('listPane'), bar = $('resizer');
    var w = store.get('listWidth', null);
    if (w) pane.style.width = w + 'px';
    bar.addEventListener('mousedown', function (e) {
      e.preventDefault();
      var startX = e.clientX, startW = pane.offsetWidth;
      bar.classList.add('dragging');
      document.body.style.userSelect = 'none';
      function move(ev) { pane.style.width = Math.max(260, startW + ev.clientX - startX) + 'px'; }
      function up() {
        bar.classList.remove('dragging');
        document.body.style.userSelect = '';
        store.set('listWidth', pane.offsetWidth);
        document.removeEventListener('mousemove', move);
        document.removeEventListener('mouseup', up);
      }
      document.addEventListener('mousemove', move);
      document.addEventListener('mouseup', up);
    });
  })();

  // ---------- Clear ----------
  $('clearBtn').addEventListener('click', function () {
    fetch('/clear_logs', { method: 'POST' }).then(function (r) {
      if (!r.ok) throw new Error('HTTP ' + r.status);
      logs = [];
      state.selectedId = null;
      scheduleRender(true);
      toast('Logs cleared');
    }).catch(function () { toast('Could not clear logs on the device'); });
  });

  // ---------- Live updates ----------
  function upsert(log) {
    var id = idOf(log);
    for (var i = 0; i < logs.length; i++) {
      if (idOf(logs[i]) === id) { logs[i] = Object.assign({}, logs[i], log); return; }
    }
    logs.unshift(log);
  }
  function setConn(s) {
    var el = $('conn');
    el.className = 'conn ' + s;
    $('connText').textContent = { connecting: 'Connecting…', connected: 'Live', disconnected: 'Disconnected, retrying…' }[s];
  }
  function resync() {
    fetch('/logs.json').then(function (r) { return r.ok ? r.json() : null; }).then(function (arr) {
      if (!Array.isArray(arr)) return;
      arr.forEach(upsert);
      logs.sort(function (a, b) { return Number(b.id) - Number(a.id); });
      scheduleRender(true);
    }).catch(function () {});
  }
  var retry = 0, everConnected = false;
  function connect() {
    setConn('connecting');
    var ws;
    try { ws = new WebSocket((location.protocol === 'https:' ? 'wss://' : 'ws://') + location.hostname + ':9090'); }
    catch (e) { return scheduleReconnect(); }
    ws.onopen = function () {
      setConn('connected');
      if (everConnected) resync();
      everConnected = true;
      retry = 0;
    };
    ws.onmessage = function (event) {
      var data;
      try { data = JSON.parse(event.data); } catch (e) { return; }
      if (!data || !data.log) return;
      upsert(data.log);
      scheduleRender(idOf(data.log) === state.selectedId);
    };
    ws.onclose = function () { setConn('disconnected'); scheduleReconnect(); };
  }
  function scheduleReconnect() { setTimeout(connect, Math.min(10000, 1000 * Math.pow(2, retry++))); }

  // ---------- Init ----------
  var iconEls = document.querySelectorAll('[data-icon]');
  for (var i = 0; i < iconEls.length; i++) {
    iconEls[i].outerHTML = icon(iconEls[i].getAttribute('data-icon'), Number(iconEls[i].getAttribute('data-size')) || 14);
  }
  applyTheme();
  renderChips();
  renderList();
  renderDetail();
  connect();
})();
</script>
</body>
</html>
''';
