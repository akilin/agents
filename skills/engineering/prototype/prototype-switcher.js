/* eslint-disable */
// @ts-nocheck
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
// Keys: A D or left right = move. W or up = like, S or down = remove the like. F = go through liked variants only. H = hide or show the bar.
// A click on the open letter also adds or removes its like. The likes stay after a reload, and reset when the list of variants changes.
(() => {
  if (typeof window === 'undefined' || customElements.get('prototype-switcher')) return; // Server render, or loaded twice.

  // ---- Style. It must be quiet: small text and no color. The open variant is bold on a grey fill, and a dot is a like.
  // The bar is light on a light page and dark on a dark page. matchPage() adds the class "dark".
  const LIGHT = '--bg: #fff; --text: #141413; --quiet: #4a4a47; --line: #00000026; --soft: #00000014; --hover: #0000000a;';
  const DARK = '--bg: #191919; --text: #f1f1f1; --quiet: #efefef; --line: #ffffff1a; --soft: #3b3b3b; --hover: #2a2a2a;';

  const CSS = `
    :host { all: initial !important; color-scheme: inherit !important; position: fixed !important; top: 0 !important; left: 0 !important; z-index: 2147483647 !important; }
    @media print { :host { display: none !important; } }
    *, *::before, *::after { box-sizing: border-box; margin: 0; padding: 0; }
    button { all: unset; box-sizing: border-box; cursor: pointer; -webkit-tap-highlight-color: transparent; }
    :focus-visible { outline: 1.5px solid var(--text); outline-offset: -1px; }

    /* 100vw includes the scrollbar. So the bar does not jump when only some variants have a scrollbar. */
    .root { ${LIGHT} position: fixed; inset: auto auto 14px 0; width: 100vw; max-width: none; height: 0; border: 0; overflow: visible; background: none; display: flex; justify-content: center; align-items: flex-end;
      font: 400 12px/1 system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; text-align: left; user-select: none; -webkit-user-select: none; }
    .root.dark { ${DARK} }
    .live { position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); white-space: nowrap; }
    .canvas { display: none; background-color: Canvas; } /* For matchPage(). */

    .bar { position: relative; flex: none; max-width: calc(100vw - 16px); height: 28px; padding: 0 3px; display: flex; align-items: center; background: var(--bg); color: var(--quiet); border-radius: 7px; box-shadow: 0 0 0 1px var(--line); }
    .bar[inert] { opacity: 0; } /* Hidden with H. It keeps its place, because matchPage() needs it. */
    .keys { display: flex; min-width: 0; }
    .key, .filter, .help { display: grid; place-items: center; height: 22px; border-radius: 5px; }
    .key:hover, .filter:hover, .help:hover { background: var(--hover); color: var(--text); }
    .key { position: relative; width: 22px; min-width: 0; }
    .key.open { background: var(--soft); color: var(--text); font-weight: 600; }
    .key.liked::after { content: ""; position: absolute; left: 50%; bottom: 1px; width: 3px; height: 3px; margin-left: -1.5px; border-radius: 50%; background: var(--text); }
    .key.faint:not(:hover) { opacity: .4; }

    /* All names are in the same cell, so the bar is as wide as the longest name and never changes width. */
    .names { display: grid; align-items: center; min-width: 0; padding: 0 8px; color: var(--text); line-height: 1.4; }
    .names > * { grid-area: 1 / 1; visibility: hidden; width: max-content; max-width: 210px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
    .names > .shown { visibility: visible; }
    .filter { min-width: 56px; padding: 0 6px; white-space: nowrap; font-variant-numeric: tabular-nums; }
    .filter[aria-pressed=true] { background: var(--soft); color: var(--text); }
    .help { width: 20px; }
    /* The list is above the bar, so it does not change the size of the bar. */
    .hotkeys { position: absolute; right: 0; bottom: calc(100% + 6px); display: grid; grid-template-columns: auto auto auto; gap: 7px 12px; padding: 10px 12px; white-space: nowrap; background: var(--bg); border-radius: 7px; box-shadow: 0 0 0 1px var(--line); visibility: hidden; pointer-events: none; }
    .help:is(:hover, :focus-visible) + .hotkeys { visibility: visible; }
    .hotkeys > span { display: flex; gap: 6px; }
    kbd { font: inherit; color: var(--text); }
    @media (max-width: 700px) { .names, .filter, .help, .hotkeys { display: none; } }`;

  // ---- Keys
  const MOVE = { a: -1, arrowleft: -1, d: 1, arrowright: 1 };
  const LIKE = { w: true, arrowup: true, s: false, arrowdown: false };
  const HOTKEYS = [['A D', '← →', 'Previous or next variant'], ['W', '↑', 'Like'], ['S', '↓', 'Remove the like'], ['F', '', 'Liked variants only'], ['H', '', 'Hide or show the bar']]; // For the list on "?".
  // These elements need the keys for themselves.
  const OWNS_KEYS = 'input, textarea, select, [contenteditable]:not([contenteditable=false]), [role=textbox], [role=combobox], [role=slider], [role=separator], [role=listbox], [role=menu], [role=tablist], [role=grid], [role=tree], [role=radiogroup]';
  const isForPage = (e) => e.defaultPrevented || e.metaKey || e.ctrlKey || e.altKey || !e.key
    || e.composedPath().some((n) => n instanceof Element && n.matches(OWNS_KEYS));

  // Any CSS color as [red, green, blue, alpha], from 0 to 255.
  let pixel; // Made on first use. A component test loads this file in jsdom, which has no canvas and logs an error for getContext().
  const rgba = (color) => {
    pixel ??= document.createElement('canvas').getContext('2d', { willReadFrequently: true });
    pixel.clearRect(0, 0, 1, 1);
    pixel.fillStyle = color;
    pixel.fillRect(0, 0, 1, 1);
    return pixel.getImageData(0, 0, 1, 1).data;
  };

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
      this.round = JSON.stringify(this.list); // Another list of variants is a new round, and its likes start empty.
      this.likes = new Set();
      try {
        const saved = JSON.parse(sessionStorage.getItem(this.store));
        if (saved?.round === this.round) this.likes = new Set(saved.likes);
      } catch {}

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
      try { sessionStorage.setItem(this.store, JSON.stringify({ round: this.round, likes: [...this.likes] })); } catch {}
      this.say(`${key} ${on ? 'liked' : 'not liked'}`);
      this.render();
    }

    filter(on) {
      this.onlyLiked = on && this.liked.length > 0;
      if (this.onlyLiked && !this.likes.has(this.current)) this.setCurrent(this.liked[0]);
      this.render();
    }

    toggleBar() {
      const { bar } = this.ui;
      bar.inert = !bar.inert;
      this.say(bar.inert ? 'Bar hidden' : 'Bar shown');
    }

    press(key, shift) { // Returns true if the key did something.
      const k = key.toLowerCase();
      if (k in MOVE) this.move(MOVE[k], this.onlyLiked || shift);
      else if (k in LIKE) this.like(this.current, LIKE[k]);
      else if (k === 'f') this.filter(!this.onlyLiked);
      else if (k === 'h') this.toggleBar();
      else return false;
      return true;
    }

    // ---- The bar
    startBar() {
      const shadow = this.shadowRoot ?? this.attachShadow({ mode: 'open' });
      shadow.innerHTML = `<style>${CSS}</style><div class="root">
        <div class="bar" role="toolbar" aria-label="Prototype variants">
          <div class="keys">${this.list.map(({ key }) => `<button class="key" data-key="${esc(key)}">${esc(key)}</button>`).join('')}</div>
          <div class="names">${this.list.map(({ key, name }) => `<span data-name="${esc(key)}">${esc(name)}</span>`).join('')}</div>
          <button class="filter"></button>
          <button class="help" aria-label="Hotkeys" aria-describedby="hotkeys">?</button>
          <div class="hotkeys" id="hotkeys" role="tooltip">${HOTKEYS.map(([letters, arrows, text]) => `${[letters, arrows].map((keys) => `<span>${keys && keys.split(' ').map((k) => `<kbd>${k}</kbd>`).join('')}</span>`).join('')}<div>${text}</div>`).join('')}</div>
        </div>
        <div class="live" aria-live="polite"></div><i class="canvas"></i></div>`;
      const $ = (s) => shadow.querySelector(s);
      this.ui = { root: $('.root'), bar: $('.bar'), canvas: $('.canvas'), filter: $('.filter'), live: $('.live'), keys: [...shadow.querySelectorAll('.key')], names: [...shadow.querySelectorAll('[data-name]')] };
      // The top layer keeps the bar in place when a parent in the page has a transform.
      try { this.ui.root.popover = 'manual'; this.ui.root.showPopover(); } catch {}

      // After a click, the keys must control the switcher and not a text field or the button.
      this.ui.root.onmousedown = (e) => { e.preventDefault(); if (document.activeElement !== this) document.activeElement?.blur(); };
      this.ui.root.onclick = (e) => {
        const b = e.target.closest('button');
        if (!b) return;
        if (b === this.ui.filter) this.filter(!this.onlyLiked);
        else if (b.dataset.key === this.current) this.like(this.current, !this.likes.has(this.current));
        else if (b.dataset.key !== undefined) this.go(b.dataset.key);
      };
      window.addEventListener('keydown', (e) => { if (!isForPage(e) && this.press(e.key, e.shiftKey)) e.preventDefault(); }, { signal: this.listeners.signal });

      // The page can change its theme while the bar is open.
      const { signal } = this.listeners, again = () => this.matchPage();
      window.matchMedia?.('(prefers-color-scheme: dark)').addEventListener('change', again, { signal }); // Old jsdom does not have it.
      const theme = new MutationObserver(again);
      for (const el of [document.documentElement, document.body]) theme.observe(el, { attributes: true });
      signal.addEventListener('abort', () => { theme.disconnect(); clearTimeout(this.later); });
    }

    // Makes the bar light or dark, as the page behind it. Small elements such as buttons and cards do not count.
    matchPage() {
      if (!document.elementsFromPoint) return; // jsdom does not have it. In a component test the bar stays light.
      const look = () => {
        if (!this.isConnected) return;
        const { root, bar, canvas } = this.ui, box = bar.getBoundingClientRect();
        const behind = document.elementsFromPoint(box.left + box.width / 2, box.top + box.height / 2)
          .filter((el) => el !== this && el.getBoundingClientRect().width >= innerWidth / 2);
        const colors = [...behind, document.body, document.documentElement, canvas].map((el) => rgba(getComputedStyle(el).backgroundColor));
        const [r, g, b] = colors.find((c) => c[3] > 127) ?? [255, 255, 255];
        root.classList.toggle('dark', r * .299 + g * .587 + b * .114 < 128);
      };
      requestAnimationFrame(() => requestAnimationFrame(look)); // A framework renders the new variant after the event.
      clearTimeout(this.later);
      this.later = setTimeout(look, 400); // The page can fade to its new color.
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
        b.title = this.fullName(k) + (open ? `\nClick or press ${liked ? 'S to remove the like' : 'W to like'}` : '');
      }
      for (const n of ui.names) n.classList.toggle('shown', n.dataset.name === this.current);
      ui.filter.setAttribute('aria-pressed', this.onlyLiked);
      ui.filter.textContent = `${count} liked`;
      ui.filter.title = this.onlyLiked ? 'Go through all variants (F)' : 'Go through liked variants only (F)';
      ui.filter.setAttribute('aria-label', `${ui.filter.title}, ${count} liked`);
      this.matchPage();
    }
  }

  customElements.define('prototype-switcher', PrototypeSwitcher);
})();
