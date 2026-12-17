// PROTOTYPE ONLY. <prototype-switcher>: a bar to switch between UI variants and like the good ones.
// One file with no dependencies and no build step. Copy it next to the prototype and do not edit the copy.
//
// Plain HTML: give each variant data-variant and data-name. The switcher shows one and hides the others.
//
//   <main data-variant="A" data-name="Table">...</main>
//   <main data-variant="B" data-name="Board" hidden>...</main>
//   <prototype-switcher></prototype-switcher>
//   <script src="prototype-switcher.js"></script>
//
// React: use PrototypeSwitcher.tsx, which loads this file.
//
// Other frameworks: pass the list as JSON and render the variant that is in the URL.
// The switcher writes ?variant= and then sends "variantchange" (event.detail.key), which bubbles to window.
//
//   <prototype-switcher variants='[{"key":"A","name":"Table"},{"key":"B","name":"Board"}]'></prototype-switcher>
//
// Keys: A D or left right = move. W or up = like, S or down = remove the like. F = go through liked variants only.
(() => {
  if (typeof window === 'undefined' || customElements.get('prototype-switcher')) return; // Server render, or loaded twice.

  // ---- Style. Change the theme here: everything below uses these tokens.
  const THEME = `
    --bar: #2d3037;        /* bar */
    --channel: #0d0e11;    /* the darker part behind the keys */
    --open: #3c404a;       /* fill of an open key without a like */
    --text: #fafbfc;
    --text-quiet: #c0c4ce;
    --like: #ffe14d;       /* yellow always means "liked" */
    --like-text: #17181c;
    --line: #ffffff33;
    --hover: #ffffff24;
    --faint: .42;          /* opacity of keys that are not important now */
    --radius: 8px;
    --radius-key: 5px;
    --size: 26px;
    --edge: inset 0 1px 0 #ffffff1f, 0 0 0 1px #ffffff2e, 0 0 0 2px #00000059;
    --shadow: 0 10px 26px -8px #000000a6;`;

  const CSS = `
    :host { all: initial !important; color-scheme: inherit !important; position: fixed !important; top: 0 !important; left: 0 !important; z-index: 2147483647 !important; }
    @media print { :host { display: none !important; } }
    *, *::before, *::after { box-sizing: border-box; margin: 0; padding: 0; }
    button { all: unset; box-sizing: border-box; cursor: pointer; -webkit-tap-highlight-color: transparent; }
    :focus-visible { outline: 2px solid #4c93ff; outline-offset: 2px; }
    svg { display: block; flex: none; }

    .root { ${THEME}
      --ring: inset 0 0 0 2px var(--text);
      /* The ring is light, so a liked key needs a dark gap between the ring and the yellow. */
      --ring-like: inset 0 0 0 2px var(--text), inset 0 0 0 3.5px var(--channel);
      /* 100vw includes the scrollbar. So the bar does not jump when only some variants have a scrollbar. */
      position: fixed; inset: auto auto 20px 0; width: 100vw; max-width: none; height: 0; border: 0; overflow: visible; background: none; display: flex; justify-content: center; align-items: flex-end;
      font: 500 12px/1.3 ui-sans-serif, system-ui, -apple-system, "Segoe UI", sans-serif; text-align: left; user-select: none; -webkit-user-select: none; -webkit-font-smoothing: antialiased; }
    .live { position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); white-space: nowrap; }

    /* Bar */
    .bar { position: relative; flex: none; width: max-content; max-width: calc(100vw - 16px); display: flex; align-items: center; gap: 2px; padding: 3px; background: var(--bar); color: var(--text); border-radius: var(--radius); box-shadow: var(--edge), var(--shadow); }
    .keys { display: flex; gap: 2px; min-width: 0; background: var(--channel); border-radius: var(--radius-key); box-shadow: inset 0 1px 3px #000; }
    .key, .filter, .help { display: grid; place-items: center; height: var(--size); border-radius: var(--radius-key); transition: background .14s, color .14s, opacity .14s; }
    .key:hover, .filter:hover, .help:hover { background: var(--hover); color: var(--text); }

    .key { width: var(--size); min-width: 0; font-weight: 600; color: var(--text-quiet); }
    .key.open { background: var(--open); color: var(--text); box-shadow: var(--ring); }
    .key.liked { background: var(--like); color: var(--like-text); font-weight: 750; }
    .key.liked.open { box-shadow: var(--ring-like); }
    .key.faint:not(:hover) { opacity: var(--faint); }

    /* All names are in the same cell, so the bar is as wide as the longest name and never changes width. */
    .names { display: grid; align-items: center; min-width: 0; padding: 0 4px; }
    .names > * { grid-area: 1 / 1; visibility: hidden; width: max-content; max-width: 210px; padding: 3px 7px; border-radius: 5px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; font-weight: 650; }
    .names > .shown { visibility: visible; }
    .names > .liked { background: var(--like); color: var(--like-text); }
    .divider { flex: none; width: 1px; height: 16px; margin: 0 5px; background: var(--line); }
    .filter { grid-auto-flow: column; align-content: center; justify-content: center; gap: 4px; min-width: 44px; padding: 0 7px; font-weight: 750; font-variant-numeric: tabular-nums; }
    .filter.none { color: var(--text-quiet); }
    .filter[aria-pressed=true] { background: var(--like); color: var(--like-text); }
    .help { width: var(--size); font-weight: 650; color: var(--text-quiet); }
    /* The list is above the bar, so it does not change the size of the bar. It has no shadow, because that would fall on the bar. */
    .hotkeys { position: absolute; right: 0; bottom: calc(100% + 8px); display: grid; grid-template-columns: auto auto auto; align-items: center; gap: 6px 10px; padding: 10px 12px; white-space: nowrap; background: var(--bar); border-radius: var(--radius); box-shadow: var(--edge); opacity: 0; visibility: hidden; pointer-events: none; transition: opacity .14s, visibility .14s; }
    .help:is(:hover, :focus-visible) + .hotkeys { opacity: 1; visibility: visible; }
    .hotkeys > span { display: flex; gap: 3px; }
    kbd { min-width: 20px; height: 20px; padding: 0 5px; border-radius: 4px; background: var(--channel); font: inherit; font-weight: 650; line-height: 20px; text-align: center; }
    @media (max-width: 700px) { .names, .divider, .filter, .help, .hotkeys { display: none; } }
    @media (prefers-reduced-motion: reduce) { * { transition: none !important; } }`;

  const FILTER_ICON = '<svg width="14" height="14" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M2.500 3.500h11L9.500 8.500v4l-3 1v-5Z"/></svg>';

  // ---- Keys
  const MOVE = { a: -1, arrowleft: -1, d: 1, arrowright: 1 };
  const LIKE = { w: true, arrowup: true, s: false, arrowdown: false };
  const HOTKEYS = [['A D', '← →', 'Previous or next variant'], ['W', '↑', 'Like'], ['S', '↓', 'Remove the like'], ['F', '', 'Liked variants only']]; // For the list on "?".
  // These elements need the keys for themselves.
  const OWNS_KEYS = 'input, textarea, select, [contenteditable]:not([contenteditable=false]), [role=textbox], [role=combobox], [role=slider], [role=separator], [role=listbox], [role=menu], [role=tablist], [role=grid], [role=tree], [role=radiogroup]';
  const isForPage = (e) => e.defaultPrevented || e.metaKey || e.ctrlKey || e.altKey || !e.key
    || e.composedPath().some((n) => n instanceof Element && n.matches(OWNS_KEYS));

  const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);

  class PrototypeSwitcher extends HTMLElement {
    static observedAttributes = ['variants'];

    connectedCallback() {
      // In plain HTML the variants can come after this element, so wait for the full page.
      if (document.readyState === 'loading' && !this.hasAttribute('variants')) {
        document.addEventListener('DOMContentLoaded', () => this.isConnected && this.start(), { once: true });
      } else this.start();
    }
    disconnectedCallback() { this.listeners?.abort(); this.listeners = null; }
    attributeChangedCallback() { if (this.listeners) this.start(); } // For example after a hot reload adds a variant.

    start() {
      this.listeners?.abort();
      this.listeners = new AbortController();
      this.readVariants();
      if (!this.list.length) return console.warn('prototype-switcher: no variants. Add data-variant elements or a variants attribute.');

      this.onlyLiked = false;
      this.store = `prototype-likes:${location.pathname}`;
      this.likes = new Set();
      try { this.likes = new Set(JSON.parse(sessionStorage.getItem(this.store)) ?? []); } catch {}

      const asked = new URLSearchParams(location.search).get('variant');
      this.current = null;
      this.startBar();
      const known = this.keys.includes(asked);
      this.setCurrent(known ? asked : this.keys[0], known || asked === null); // Correct an unknown ?variant= in the URL.
      this.render();
    }

    readVariants() {
      const json = this.getAttribute('variants');
      this.inPage = json === null;
      if (this.inPage) {
        const found = new Map();
        for (const el of document.querySelectorAll('[data-variant]')) found.set(el.dataset.variant, el.dataset.name ?? found.get(el.dataset.variant));
        this.list = [...found].map(([key, name]) => ({ key, name }));
        if (!document.getElementById('prototype-switcher-hide')) {
          const style = Object.assign(document.createElement('style'), { id: 'prototype-switcher-hide', textContent: '[data-variant][hidden]{display:none!important}' });
          document.head.append(style);
        }
      } else {
        try { this.list = JSON.parse(json).map((v) => (typeof v === 'string' ? { key: v } : v)); } catch { this.list = []; }
      }
      this.list = this.list.map(({ key, name }) => ({ key: String(key), name: name ?? '' }));
    }

    // ---- State
    get keys() { return this.list.map((v) => v.key); }
    get liked() { return this.keys.filter((k) => this.likes.has(k)); }
    fullName(key) { return `${key} ${this.list.find((v) => v.key === key)?.name ?? ''}`.trim(); }

    setCurrent(key, silent = false) {
      if (key === this.current) return;
      this.current = key;
      if (this.inPage) for (const el of document.querySelectorAll('[data-variant]')) el.hidden = el.dataset.variant !== key;
      if (silent) return;
      const url = new URL(location.href);
      url.searchParams.set('variant', key);
      try { history.replaceState(history.state, '', url); } catch {} // A browser can refuse this for a file: page.
      this.dispatchEvent(new CustomEvent('variantchange', { detail: { key }, bubbles: true, composed: true }));
    }

    go(key) {
      this.setCurrent(key);
      this.say(this.fullName(key));
      this.render();
    }

    move(by, onlyLiked) {
      const pool = onlyLiked && this.liked.length ? this.liked : this.keys;
      let i = pool.indexOf(this.current);
      if (i < 0) { // The open variant is not in the pool, so start from its place in the full list.
        const at = this.keys.indexOf(this.current), next = pool.findIndex((k) => this.keys.indexOf(k) > at);
        i = (next < 0 ? pool.length : next) - (by > 0 ? 1 : 0);
      }
      this.go(pool[(i + by + pool.length) % pool.length]);
    }

    like(key, on) {
      if (on === this.likes.has(key)) return;
      on ? this.likes.add(key) : this.likes.delete(key);
      if (!this.liked.length) this.onlyLiked = false;
      try { sessionStorage.setItem(this.store, JSON.stringify([...this.likes])); } catch {}
      this.say(`${key} ${on ? 'liked' : 'not liked'}`);
      this.render();
    }

    filter(on) {
      this.onlyLiked = on && this.liked.length > 0;
      if (this.onlyLiked && !this.likes.has(this.current)) this.setCurrent(this.liked[0]);
      this.render();
    }

    press(key, shift) { // Returns true if the key did something.
      const k = key.toLowerCase();
      if (k in MOVE) this.move(MOVE[k], this.onlyLiked || shift);
      else if (k in LIKE) this.like(this.current, LIKE[k]);
      else if (k === 'f') this.filter(!this.onlyLiked);
      else return false;
      return true;
    }

    // ---- The bar
    startBar() {
      const shadow = this.shadowRoot ?? this.attachShadow({ mode: 'open' });
      shadow.innerHTML = `<style>${CSS}</style><div class="root">
        <div class="bar" role="toolbar" aria-label="Prototype variants">
          <div class="keys">${this.list.map(({ key }) => `<button class="key" data-key="${esc(key)}">${esc(key)}</button>`).join('')}</div>
          <div class="names">${this.list.map(({ key, name }) => `<span data-name="${esc(key)}">${esc(key)}&ensp;${esc(name)}</span>`).join('')}</div>
          <span class="divider"></span>
          <button class="filter">${FILTER_ICON}<span></span></button>
          <button class="help" aria-label="Hotkeys" aria-describedby="hotkeys">?</button>
          <div class="hotkeys" id="hotkeys" role="tooltip">${HOTKEYS.map(([letters, arrows, text]) => `${[letters, arrows].map((keys) => `<span>${keys && keys.split(' ').map((k) => `<kbd>${k}</kbd>`).join('')}</span>`).join('')}<div>${text}</div>`).join('')}</div>
        </div>
        <div class="live" aria-live="polite"></div></div>`;
      const $ = (s) => shadow.querySelector(s);
      this.ui = { root: $('.root'), filter: $('.filter'), live: $('.live'), keys: [...shadow.querySelectorAll('.key')], names: [...shadow.querySelectorAll('[data-name]')] };
      // The top layer keeps the bar in place when a parent in the page has a transform.
      try { this.ui.root.popover = 'manual'; this.ui.root.showPopover(); } catch {}

      // After a click, the keys must control the switcher and not a text field or the button.
      this.ui.root.onmousedown = (e) => { e.preventDefault(); if (document.activeElement !== this) document.activeElement?.blur(); };
      this.ui.root.onclick = (e) => {
        const b = e.target.closest('button');
        if (!b) return;
        if (b === this.ui.filter) this.filter(!this.onlyLiked);
        else if (b.dataset.key !== undefined) this.go(b.dataset.key);
      };
      window.addEventListener('keydown', (e) => { if (!isForPage(e) && this.press(e.key, e.shiftKey)) e.preventDefault(); }, { signal: this.listeners.signal });
    }

    say(text) { if (this.ui) this.ui.live.textContent = text; }

    render() {
      const { ui } = this, count = this.liked.length;
      for (const b of ui.keys) {
        const k = b.dataset.key, open = k === this.current, liked = this.likes.has(k);
        b.classList.toggle('open', open);
        b.classList.toggle('liked', liked);
        b.classList.toggle('faint', !open && !liked && this.onlyLiked);
        b.setAttribute('aria-pressed', open);
        b.setAttribute('aria-label', `${this.fullName(k)}${liked ? ', liked' : ''}`);
        b.title = `${this.fullName(k)}\nW likes the open variant, S removes the like`;
      }
      for (const n of ui.names) {
        n.classList.toggle('shown', n.dataset.name === this.current);
        n.classList.toggle('liked', this.likes.has(n.dataset.name));
      }
      ui.filter.classList.toggle('none', !count);
      ui.filter.setAttribute('aria-pressed', this.onlyLiked);
      ui.filter.lastElementChild.textContent = count;
      ui.filter.title = this.onlyLiked ? 'Go through all variants (F)' : 'Go through liked variants only (F)';
      ui.filter.setAttribute('aria-label', `${ui.filter.title}, ${count} liked`);
    }
  }

  customElements.define('prototype-switcher', PrototypeSwitcher);
})();
