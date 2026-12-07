import Foundation

enum Injected {

    static func jsString(_ s: String) -> String {
        let data = try? JSONSerialization.data(withJSONObject: [s], options: [])
        guard let data = data,
              let json = String(data: data, encoding: .utf8),
              json.count >= 2 else {
            return "\"\""
        }
        return String(json.dropFirst().dropLast())
    }

    static let script: String = #"""
(function () {
  if (window.qixia && window.qixia.__qx) {
    try { window.qixia.theme(window.qixia.__dark, window.qixia.__scale); } catch (e) {}
    return;
  }

  var Q = { __qx: 1, __dark: false, __scale: 1.0, __hideChrome: false, __menu: null, __sendBtn: null, __sending: false, __lastSendOk: null };
  var observer = null;
  var scheduled = false;

  var BASE = [
    'html, body { background: #efe7de !important; }',
    'body, body *, textarea, input { font-family: -apple-system, "PingFang SC", "Helvetica Neue", Arial, sans-serif !important; }',
    'body { -webkit-text-size-adjust: 100% !important; -webkit-tap-highlight-color: transparent; }',
    '::-webkit-scrollbar { display: none !important; }',
    '[data-qx-hidden="1"] { display: none !important; }',
    '[data-qx-nocomposer="1"] { display: none !important; }',
    '.qx-avatar { display: none !important; }'
  ].join('\n');

  var LIGHT = [
    '.qx-bubble { background: #ffffff !important; color: #111b21 !important;',
    '  border-radius: 10px !important; padding: 8px 12px !important;',
    '  box-shadow: 0 1px 0.5px rgba(11,20,26,0.12) !important;',
    '  display: inline-block !important; width: fit-content !important; max-width: 84% !important;',
    '  line-height: 1.45 !important; margin: 3px 0 !important;',
    '  animation: qxPop 0.22s ease-out both !important; }',
    '.qx-bubble[data-qx-side="self"] { background: #d9fdd3 !important; }',
    '[data-qx-green="1"] { background: #008069 !important; box-shadow: none !important; }',
    '[data-qx-green="1"] * { color: #ffffff !important; fill: #ffffff !important; }',
    '[data-qx-green="1"] svg { filter: brightness(0) invert(1) !important; }',
    '@keyframes qxPop { from { opacity: 0; transform: translateY(6px) scale(0.99); } to { opacity: 1; transform: none; } }'
  ].join('\n');

  var DARK = [
    '.qx-bubble { background: #1f2c34 !important; color: #e9edef !important; box-shadow: none !important; }',
    '.qx-bubble[data-qx-side="self"] { background: #005c4b !important; }'
  ].join('\n');

  function styleNode() {
    var s = document.getElementById('qx-style');
    if (!s) {
      s = document.createElement('style');
      s.id = 'qx-style';
      document.head.appendChild(s);
    }
    var parts = [BASE, Q.__dark ? DARK : LIGHT];
    if (Q.__dark) parts.push('html, body { background: #0b141a !important; }');
    s.textContent = parts.join('\n');
  }

  function inputBox() {
    var t = document.querySelector('textarea');
    if (t) return t;
    var c = document.querySelector('[contenteditable="true"][role="textbox"]');
    if (c) return c;
    var all = document.querySelectorAll('[contenteditable="true"]');
    return all.length ? all[all.length - 1] : null;
  }

  function scroller() {
    var best = null, area = 0;
    var all = document.body.getElementsByTagName('div');
    for (var i = 0; i < all.length; i++) {
      var d = all[i];
      var st = window.getComputedStyle(d);
      var oy = st.overflowY;
      if ((oy === 'auto' || oy === 'scroll') && d.scrollHeight > d.clientHeight + 80) {
        var a = d.clientWidth * d.clientHeight;
        if (a > area) { area = a; best = d; }
      }
    }
    return best;
  }

  function topBar() {
    var vw = window.innerWidth;
    var best = null;
    var all = document.querySelectorAll('header, div, nav');
    for (var i = 0; i < all.length; i++) {
      var el = all[i];
      var r = el.getBoundingClientRect();
      if (r.top <= 12 && r.height > 34 && r.height < 120 && r.width > vw * 0.82) {
        if (!best) { best = el; continue; }
        if (r.height < best.getBoundingClientRect().height) best = el;
      }
    }
    return best;
  }

  function rememberMenu(bar) {
    if (!bar || Q.__menu) return;
    var cs = bar.querySelectorAll('button, [role="button"], div[role="button"]');
    var list = [];
    for (var i = 0; i < cs.length; i++) {
      var r = cs[i].getBoundingClientRect();
      if (r.width > 0 && r.left < window.innerWidth * 0.4) {
        list.push({ el: cs[i], left: r.left });
      }
    }
    if (!list.length && cs.length) {
      for (var j = 0; j < cs.length; j++) list.push({ el: cs[j], left: window.innerWidth });
    }
    list.sort(function (a, b) { return a.left - b.left; });
    Q.__menu = list.length ? list[0].el : null;
  }

  function hideComposer() {
    var box = inputBox();
    if (!box) return;
    var p = box;
    var best = null;
    for (var k = 0; k < 6 && p.parentElement; k++) {
      p = p.parentElement;
      var st = window.getComputedStyle(p);
      var r = p.getBoundingClientRect();
      if (r.width < window.innerWidth * 0.6) continue;
      if (st.position === 'fixed' || st.position === 'sticky' || st.position === 'absolute') {
        best = p;
        break;
      }
      if (r.height < 320 && r.height > 60) best = p;
    }
    if (best) best.setAttribute('data-qx-nocomposer', '1');
  }

  function hideChrome() {
    try {
      var bar = topBar();
      if (bar) {
        rememberMenu(bar);
        bar.setAttribute('data-qx-green', '1');
        if (Q.__hideChrome) bar.setAttribute('data-qx-hidden', '1');
        else bar.removeAttribute('data-qx-hidden');
      }

      if (!Q.__hideChrome) {
        Q.__sendBtn = null;
        var marked = document.querySelectorAll('[data-qx-hidden="1"], [data-qx-nocomposer="1"]');
        for (var i = 0; i < marked.length; i++) {
          marked[i].removeAttribute('data-qx-hidden');
          marked[i].removeAttribute('data-qx-nocomposer');
        }
        return;
      }

      var texts = document.querySelectorAll('div, p, span');
      for (var j = 0; j < texts.length; j++) {
        var t = (texts[j].innerText || '').trim();
        if (t.length < 30 && /内容由\s*AI\s*生成/.test(t)) {
          texts[j].setAttribute('data-qx-hidden', '1');
        }
      }

      captureSendBtn();
      hideComposer();

      var imgs = document.querySelectorAll('img');
      for (var m = 0; m < imgs.length; m++) {
        var ir = imgs[m].getBoundingClientRect();
        if (ir.width > 0 && ir.width < 56) imgs[m].classList.add('qx-avatar');
      }
    } catch (e) {}
  }

  function rows() {
    var sc = scroller();
    if (!sc) return [];
    var out = [];
    for (var i = 0; i < sc.children.length; i++) {
      var el = sc.children[i];
      var r = el.getBoundingClientRect();
      if (r.height > 14 && (el.innerText || '').trim().length > 0) out.push(el);
    }
    return out;
  }

  function leafText(row) {
    var best = null, bestLen = 0;
    var all = row.querySelectorAll('p, div, span, li');
    for (var i = 0; i < all.length; i++) {
      var el = all[i];
      if (el.children.length > 1) continue;
      var t = (el.innerText || '').trim();
      if (!t) continue;
      var r = el.getBoundingClientRect();
      if (r.width < 48 || r.height < 14) continue;
      if (t.length > bestLen) { bestLen = t.length; best = el; }
    }
    if (!best) best = row;
    return best;
  }

  function tagBubbles() {
    var list = rows();
    var tagged = [];
    for (var i = 0; i < list.length; i++) {
      var leaf = leafText(list[i]);
      if (!leaf) continue;
      if (leaf.classList.contains('qx-bubble')) { tagged.push(leaf); continue; }
      var r = leaf.getBoundingClientRect();
      var cx = r.left + r.width / 2;
      leaf.classList.add('qx-bubble');
      leaf.setAttribute('data-qx-side', cx > window.innerWidth * 0.55 ? 'self' : 'other');
      tagged.push(leaf);
    }
    var old = document.querySelectorAll('.qx-bubble');
    for (var k = 0; k < old.length; k++) {
      var still = false;
      for (var n = 0; n < tagged.length; n++) { if (old[k] === tagged[n]) { still = true; break; } }
      if (!still) { old[k].classList.remove('qx-bubble'); old[k].removeAttribute('data-qx-side'); }
    }
  }

  function composerButtons() {
    var box = inputBox();
    var out = [];
    if (!box) return out;
    var p = box;
    var container = null;
    for (var k = 0; k < 6 && p.parentElement; k++) {
      p = p.parentElement;
      var r = p.getBoundingClientRect();
      if (r.width > window.innerWidth * 0.6) { container = p; if (r.height < 240) break; }
    }
    if (!container) return out;
    var btns = container.querySelectorAll('button, [role="button"], div[role="button"]');
    for (var i = 0; i < btns.length; i++) {
      var b = btns[i];
      if (b.tagName === 'INPUT') continue;
      if (b.querySelector('input[type="file"]')) continue;
      var lab = (b.getAttribute('aria-label') || b.getAttribute('title') || '') + '';
      if (/attach|upload|file|附件|上传|图片|相册/i.test(lab)) continue;
      var br = b.getBoundingClientRect();
      if (br.width > 0 && br.height > 0 && br.width < 90 && br.height < 90) {
        out.push({ el: b, right: br.right, top: br.top });
      }
    }
    out.sort(function (a, b) { return b.right - a.right; });
    return out;
  }

  function clearCheck(text) {
    var box = inputBox();
    if (!box) return false;
    var v = box.tagName === 'TEXTAREA' ? (box.value || '') : (box.textContent || '');
    return v.trim().length === 0 || v !== text;
  }

  function valueOf(el) {
    return el ? ((el.tagName === 'TEXTAREA' ? el.value : el.textContent) || '') : '';
  }

  function captureSendBtn() {
    if (Q.__sendBtn && document.contains(Q.__sendBtn)) return;
    var list = composerButtons();
    Q.__sendBtn = list.length ? list[0].el : null;
  }

  function press(el) {
    if (!el) return;
    var types = ['pointerdown', 'mousedown', 'pointerup', 'mouseup', 'click'];
    for (var i = 0; i < types.length; i++) {
      try {
        var ev;
        if (types[i].indexOf('pointer') === 0 && window.PointerEvent) {
          ev = new PointerEvent(types[i], { bubbles: true, cancelable: true, pointerType: 'mouse', isPrimary: true });
        } else {
          ev = new MouseEvent(types[i], { bubbles: true, cancelable: true });
        }
        el.dispatchEvent(ev);
      } catch (err) {}
    }
    try { if (typeof el.click === 'function') el.click(); } catch (err) {}
  }

  Q.send = function () {
    if (Q.__sending) return false;
    var box = inputBox();
    if (!box) { Q.__lastSendOk = false; return false; }
    var before = valueOf(box);
    if (before.trim() === '') { Q.__lastSendOk = false; return false; }
    Q.__sending = true;
    var tries = 0;

    function finish(ok) {
      Q.__sending = false;
      Q.__lastSendOk = ok;
      if (!ok) {
        try { Q.setHideChrome(false); } catch (e) {}
      }
    }

    function step() {
      var now = valueOf(inputBox());
      if (now.trim() === '' && before.trim() !== '') { finish(true); return; }
      if (tries <= 2) {
        if (!Q.__sendBtn || !document.contains(Q.__sendBtn)) { Q.__sendBtn = null; captureSendBtn(); }
        press(Q.__sendBtn);
      } else if (tries <= 3) {
        var el = inputBox();
        if (el) el.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', code: 'Enter', keyCode: 13, which: 13, bubbles: true, cancelable: true }));
      } else {
        finish(false);
        return;
      }
      tries++;
      setTimeout(step, 420);
    }

    step();
    return true;
  };

  Q.fill = function (text) {
    var el = inputBox();
    if (!el) return false;
    el.focus();
    if (el.tagName === 'TEXTAREA') {
      var desc = Object.getOwnPropertyDescriptor(el.constructor.prototype, 'value');
      if (desc && desc.set) { desc.set.call(el, text); } else { el.value = text; }
    } else {
      try {
        document.execCommand('selectAll', false, null);
        document.execCommand('insertText', false, text);
      } catch (e) { el.textContent = text; }
    }
    el.dispatchEvent(new Event('input', { bubbles: true }));
    el.dispatchEvent(new Event('change', { bubbles: true }));
    return true;
  };

  Q.scrollBottom = function () {
    var sc = scroller();
    if (sc) sc.scrollTop = sc.scrollHeight;
  };

  Q.openHistory = function () {
    try {
      if (Q.__menu) { Q.__menu.click(); return true; }
      var bar = document.querySelector('[data-qx-hidden="1"]');
      if (bar) {
        var cs = bar.querySelectorAll('button, [role="button"], div[role="button"]');
        if (cs.length) { cs[0].click(); return true; }
      }
    } catch (e) {}
    return false;
  };

  Q.resume = function () {
    try {
      var path = location.pathname || '';
      if (/\/a\/chat\/s\//.test(path)) {
        localStorage.setItem('qx.lastChat', location.href);
        return;
      }
      var last = localStorage.getItem('qx.lastChat');
      if (last && (path === '/' || path === '') && !sessionStorage.getItem('qx.resumed')) {
        sessionStorage.setItem('qx.resumed', '1');
        location.replace(last);
      }
    } catch (e) {}
  };

  Q.status = function () {
    var body = document.body;
    var len = body ? (body.innerText || '').replace(/\s+/g, '').length : 0;
    var input = inputBox();
    if (len < 8 && !input) return 'blank:len=' + len;
    return 'ok:len=' + len + ':input=' + (input ? input.tagName : 'none');
  };

  Q.diagSummary = function () {
    var body = document.body;
    var errs = window.__qxErrors || [];
    return '文字长度=' + (body ? (body.innerText || '').replace(/\s+/g, '').length : -1) +
      ' 元素=' + document.querySelectorAll('*').length +
      ' 脚本=' + document.querySelectorAll('script').length +
      ' 错误=' + (errs.length ? errs[0].slice(0, 110) : '无');
  };

  Q.diag = function () {
    var body = document.body;
    return JSON.stringify({
      url: location.href,
      title: document.title,
      bodyLen: body ? (body.innerText || '').length : -1,
      bodyText: body ? (body.innerText || '').slice(0, 500) : '',
      elementCount: document.querySelectorAll('*').length,
      hasInput: !!inputBox(),
      bubbles: document.querySelectorAll('.qx-bubble').length,
      menu: Q.__menu ? 'yes' : 'no',
      sendBtn: Q.__sendBtn ? (Q.__sendBtn.tagName + '.' + String(Q.__sendBtn.className || '').slice(0, 30)) : 'none',
      inputValue: valueOf(inputBox()).length,
      errors: (window.__qxErrors || []).slice(0, 10),
      ua: navigator.userAgent
    }, null, 1);
  };

  window.qixia = Q;
  styleNode();
  hideChrome();
  tagBubbles();
  Q.resume();

  document.addEventListener('keydown', function (e) {
    if (!Q.__hideChrome) return;
    if (Q.__sending) return;
    if (e.key === 'Enter' && !e.shiftKey && e.target && e.target.tagName === 'TEXTAREA') {
      e.preventDefault();
      Q.send();
    }
  }, true);

  if (window.MutationObserver) {
    observer = new MutationObserver(function () { scheduleTag(); });
    observer.observe(document.body, { childList: true, subtree: true });
  }

  function scheduleTag() {
    if (scheduled) return;
    scheduled = true;
    setTimeout(function () {
      scheduled = false;
      try { hideChrome(); } catch (e) {}
      try { tagBubbles(); } catch (e) {}
      try { Q.resume(); } catch (e) {}
    }, 240);
  }
})();
"""#
}
