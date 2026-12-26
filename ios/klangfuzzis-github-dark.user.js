// ==UserScript==
// @name        Klangfuzzis - GitHub Dark (iOS Safari)
// @namespace   github.com/lappesj/klangfuzzis-github-dark
// @version     1.0.0
// @description Loads and caches Klangfuzzis GitHub Dark CSS in Safari via Userscripts
// @author      lappesj
// @match       *://klangfuzzis.de/*
// @match       *://*.klangfuzzis.de/*
// @run-at      document-start
// @grant       GM.xmlHttpRequest
// @grant       GM_xmlhttpRequest
// ==/UserScript==

(function () {
    'use strict';

    const CSS_URL = 'https://raw.githubusercontent.com/lappesj/klangfuzzis-github-dark/main/klangfuzzis-github-dark.user.css';
    const CACHE_KEY = 'kf_github_dark_css';
    const TS_KEY = 'kf_github_dark_ts';
    const STYLE_ID = 'kf-github-dark';
    const TTL_MS = 10 * 60 * 1000;

    function unwrapUserCss(raw) {
        const match = raw.match(/@-moz-document[^{]+\{([\s\S]*)\}\s*$/);
        const css = match ? match[1] : raw;
        return css.includes('--kf-bg-canvas') ? css : '';
    }

    function ensureStyle(css) {
        if (!css) return;
        let el = document.getElementById(STYLE_ID);
        if (!el) {
            el = document.createElement('style');
            el.id = STYLE_ID;
        }
        if (el.textContent !== css) {
            el.textContent = css;
        }
        const target = document.head || document.documentElement;
        if (target && el.parentNode !== target) {
            target.appendChild(el);
        } else if (document.head && document.head.lastElementChild !== el) {
            document.head.appendChild(el);
        }
    }

    function syncThemeColor() {
        if (!document.head) return;
        let meta = document.querySelector('meta[name="theme-color"]');
        if (!meta) {
            meta = document.createElement('meta');
            meta.name = 'theme-color';
            document.head.appendChild(meta);
        }
        meta.content = '#010409';
    }

    function fetchRawCss() {
        if (typeof GM !== 'undefined' && typeof GM.xmlHttpRequest === 'function') {
            return new Promise((resolve, reject) => {
                GM.xmlHttpRequest({
                    method: 'GET',
                    url: CSS_URL,
                    onload: (res) => (res.status >= 200 && res.status < 300 ? resolve(res.responseText) : reject(new Error(String(res.status)))),
                    onerror: reject
                });
            });
        }
        if (typeof GM_xmlhttpRequest === 'function') {
            return new Promise((resolve, reject) => {
                GM_xmlhttpRequest({
                    method: 'GET',
                    url: CSS_URL,
                    onload: (res) => (res.status >= 200 && res.status < 300 ? resolve(res.responseText) : reject(new Error(String(res.status)))),
                    onerror: reject
                });
            });
        }
        return fetch(CSS_URL, { cache: 'no-store' }).then((res) => {
            if (!res.ok) throw new Error(String(res.status));
            return res.text();
        });
    }

    let cachedCss = '';
    let lastTs = 0;
    try {
        cachedCss = localStorage.getItem(CACHE_KEY) || '';
        lastTs = Number(localStorage.getItem(TS_KEY) || '0');
    } catch (e) {}

    if (cachedCss) {
        ensureStyle(cachedCss);
    }

    function pinAfterHeadStyles() {
        syncThemeColor();
        const el = document.getElementById(STYLE_ID);
        if (el && document.head) {
            document.head.appendChild(el);
        }
    }

    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', pinAfterHeadStyles, { once: true });
    } else {
        pinAfterHeadStyles();
    }
    window.addEventListener('load', pinAfterHeadStyles, { once: true });

    if (!cachedCss || Date.now() - lastTs > TTL_MS) {
        fetchRawCss()
            .then((raw) => {
                const css = unwrapUserCss(raw);
                if (!css) return;
                ensureStyle(css);
                syncThemeColor();
                try {
                    localStorage.setItem(CACHE_KEY, css);
                    localStorage.setItem(TS_KEY, String(Date.now()));
                } catch (e) {}
            })
            .catch(() => {});
    }
})();
