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

  var Q = { __qx: 1, __dark: false, __scale: 1.0, __hideChrome: true };
  var observer = null;
  var scheduled = false;

  var BASE = [
    'html, body { background: #efe7de !important; }',
    'body, body *, textarea, input { font-family: -apple-system, "PingFang SC", "Helvetica Neue", Arial, sans-serif !important; }',
    'body { -webkit-text-size-adjust: 100% !important; -webkit-tap-highlight-color: transparent; }',
    '::-webkit-scrollbar { display: none !important; }',
    '[data-qx-hidden="1"] { display: none !important; }',
    '.qx-avatar { display: none !important; }',
    '[data-qx-stash="1"] { transform: translateY(140%) !important; opacity: 0 !important; pointer-events: none !important; }'
  ].join('\n');

  var LIGHT = [
    '.qx-bubble { background: #ffffff !important; color: #111b21 !important;',
    '  border-radius: 10px !important; padding: 8px 12px !important;',
    '  box-shadow: 0 1px 0.5px rgba(11,20,26,0.12) !important;',
    '  display: inline-block !important; width: fit-content !important; max-width: 84% !important;',
    '  line-height: 1.45 !important; margin: 3px 0 !important;',
    '  animation: qxPop 0.22s ease-out both !important; }',
    '.qx-bubble[data-qx-side="self"] { background: #d9fdd3 !important; }',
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
        var br = best.getBoundingClientRect();
        if (r.height < br.height) best = el;
      }
    }
    return best;
  }

  function hideChrome() {
    try {
      if (!Q.__hideChrome) {
        var marked = document.querySelectorAll('[data-qx-hidden="1"], [data-qx-stash="1"]');
        for (var i = 0; i < marked.length; i++) {
          marked[i].removeAttribute('data-qx-hidden');
          marked[i].removeAttribute('data-qx-stash');
        }
        return;
      }

      var bar = topBar();
      if (bar) bar.setAttribute('data-qx-hidden', '1');

      var texts = document.querySelectorAll('div, p, span');
      for (var j = 0; j < texts.length; j++) {
        var t = (texts[j].innerText || '').trim();
        if (t.length < 30 && /内容由\s*AI\s*生成/.test(t)) {
          texts[j].setAttribute('data-qx-hidden', '1');
        }
      }

      var box = inputBox();
      if (box) {
        var p = box;
        for (var k = 0; k < 4 && p.parentElement; k++) {
          p = p.parentElement;
          var rr = p.getBoundingClientRect();
          if (rr.height < 200 && rr.width > window.innerWidth * 0.7) {
            p.setAttribute('data-qx-stash', '1');
            break;
          }
        }
      }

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
      var row = list[i];
      var leaf = leafText(row);
      if (!leaf) continue;
      if (leaf.classList.contains('qx-bubble')) { tagged.push(leaf); continue; }
      var r = leaf.getBoundingClientRect();
      var cx = r.left + r.width / 2;
      var side = cx > window.innerWidth * 0.55 ? 'self' : 'other';
      leaf.classList.add('qx-bubble');
      leaf.setAttribute('data-qx-side', side);
      tagged.push(leaf);
    }
    var old = document.querySelectorAll('.qx-bubble');
    for (var k = 0; k < old.length; k++) {
      var still = false;
      for (var n = 0; n < tagged.length; n++) { if (old[k] === tagged[n]) { still = true; break; } }
      if (!still) { old[k].classList.remove('qx-bubble'); old[k].removeAttribute('data-qx-side'); }
    }
  }

  function scheduleTag() {
    if (scheduled) return;
    scheduled = true;
    setTimeout(function () {
      scheduled = false;
      try { hideChrome(); } catch (e) {}
      try { tagBubbles(); } catch (e) {}
    }, 240);
  }

  Q.theme = function (dark, scale) {
    Q.__dark = !!dark;
    Q.__scale = scale || 1.0;
    document.documentElement.style.webkitTextSizeAdjust = (Q.__scale * 100) + '%';
    styleNode();
    hideChrome();
    tagBubbles();
  };

  Q.setHideChrome = function (on) {
    Q.__hideChrome = !!on;
    hideChrome();
    tagBubbles();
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

  Q.send = function () {
    var btn = document.querySelector('button[type="submit"]');
    if (!btn) {
      var all = document.querySelectorAll('button, [role="button"], div[role="button"]');
      var guess = [];
      for (var i = 0; i < all.length; i++) {
        var b = all[i];
        var label = (b.getAttribute('aria-label') || b.getAttribute('title') || '') + '';
        if (/发送|send/i.test(label)) { btn = b; break; }
        var r = b.getBoundingClientRect();
        if (r.width > 0 && r.height > 0 && r.width < 80 && r.height < 80 && r.top > window.innerHeight * 0.45) {
          guess.push([b, r]);
        }
      }
      if (!btn && guess.length) {
        var best = null, bestY = -1;
        for (var g = 0; g < guess.length; g++) {
          if (guess[g][1].top > bestY) { bestY = guess[g][1].top; best = guess[g][0]; }
        }
        btn = best;
      }
    }
    if (btn) { btn.click(); return true; }
    var el = inputBox();
    if (el) {
      el.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', code: 'Enter', keyCode: 13, which: 13, bubbles: true }));
      return true;
    }
    return false;
  };

  Q.scrollBottom = function () {
    var sc = scroller();
    if (sc) sc.scrollTop = sc.scrollHeight;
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
      scripts: document.querySelectorAll('script').length,
      hasInput: !!inputBox(),
      bubbles: document.querySelectorAll('.qx-bubble').length,
      errors: (window.__qxErrors || []).slice(0, 10),
      ua: navigator.userAgent
    }, null, 1);
  };

  window.qixia = Q;
  styleNode();
  hideChrome();
  tagBubbles();

  document.addEventListener('keydown', function (e) {
    if (!Q.__hideChrome) return;
    if (e.key === 'Enter' && !e.shiftKey && e.target && e.target.tagName === 'TEXTAREA') {
      e.preventDefault();
      Q.send();
    }
  }, true);

  if (window.MutationObserver) {
    observer = new MutationObserver(function () { scheduleTag(); });
    observer.observe(document.body, { childList: true, subtree: true });
    setTimeout(function () { scheduleTag(); }, 800);
  }
})();
"""#
}
