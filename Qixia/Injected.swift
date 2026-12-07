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

  var Q = { __qx: 1, __dark: false, __scale: 1.0 };
  var observer = null;
  var scheduled = false;

  var BASE = [
    'html, body { background: #efe7de !important; }',
    'body, body *, textarea, input { font-family: -apple-system, "PingFang SC", "Helvetica Neue", Arial, sans-serif !important; }',
    'body { -webkit-tap-highlight-color: transparent; }',
    '::-webkit-scrollbar { display: none; }'
  ].join('\n');

  var LIGHT = [
    '.qx-bubble { background: #ffffff !important; color: #111b21 !important; border-radius: 9px !important;',
    '  padding: 7px 11px !important; box-shadow: 0 1px 0.5px rgba(11,20,26,0.13) !important;',
    '  max-width: 86% !important; line-height: 1.42 !important; }',
    '.qx-bubble[data-qx-side="self"] { background: #d9fdd3 !important; }',
    '.qx-composer { background: #ffffff !important; border-radius: 22px !important; }',
    '.qx-send { background: #008069 !important; color: #ffffff !important; border-radius: 50% !important; }',
    '.qx-avatar { border-radius: 50% !important; }'
  ].join('\n');

  var DARK = [
    '.qx-bubble { background: #1f2c34 !important; color: #e9edef !important; box-shadow: none !important; }',
    '.qx-bubble[data-qx-side="self"] { background: #005c4b !important; }',
    '.qx-composer { background: #1f2c34 !important; }',
    '.qx-send { background: #00a884 !important; }'
  ].join('\n');

  function styleNode() {
    var s = document.getElementById('qx-style');
    if (!s) {
      s = document.createElement('style');
      s.id = 'qx-style';
      document.head.appendChild(s);
    }
    var parts = [BASE, Q.__dark ? DARK : LIGHT];
    if (Q.__dark) {
      parts.push('html, body { background: #0b141a !important; }');
      parts.push('.qx-bubble { color: #e9edef !important; }');
    }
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

  function sideOf(el) {
    try {
      var r = el.getBoundingClientRect();
      var cx = r.left + r.width / 2;
      return cx > window.innerWidth * 0.55 ? 'self' : 'other';
    } catch (e) { return 'other'; }
  }

  function tagBubbles() {
    var markdown = [];
    var nodes = document.querySelectorAll('[class*="markdown"], [class*="message"], [class*="bubble"]');
    for (var i = 0; i < nodes.length; i++) {
      var n = nodes[i];
      var isLeaf = true;
      var inner = n.querySelectorAll('[class*="markdown"]');
      if (inner.length) isLeaf = false;
      if (isLeaf) markdown.push(n);
    }
    for (var j = 0; j < markdown.length; j++) {
      var m = markdown[j];
      if (m.closest('.qx-bubble')) continue;
      var text = (m.textContent || '').trim();
      if (text.length < 2) continue;
      m.classList.add('qx-bubble');
      m.setAttribute('data-qx-side', sideOf(m));
    }

    var box = inputBox();
    if (box) {
      var wrap = box.parentElement;
      for (var k = 0; k < 3 && wrap; k++) {
        if (wrap.getBoundingClientRect().height < 90) {
          wrap.classList.add('qx-composer');
          break;
        }
        wrap = wrap.parentElement;
      }
    }
  }

  function scheduleTag() {
    if (scheduled) return;
    scheduled = true;
    setTimeout(function () {
      scheduled = false;
      try { tagBubbles(); } catch (e) {}
    }, 260);
  }

  Q.theme = function (dark, scale) {
    Q.__dark = !!dark;
    Q.__scale = scale || 1.0;
    document.documentElement.style.webkitTextSizeAdjust = (Q.__scale * 100) + '%';
    styleNode();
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
      var box = inputBox();
      var scope = box ? box.closest('div') : null;
      var guess = [];
      var all = document.querySelectorAll('button, [role="button"], div[role="button"]');
      for (var i = 0; i < all.length; i++) {
        var b = all[i];
        var label = (b.getAttribute('aria-label') || b.getAttribute('title') || '') + '';
        if (/发送|send/i.test(label)) { btn = b; break; }
        var r = b.getBoundingClientRect();
        if (r.width > 0 && r.height > 0 && r.width < 70 && r.height < 70) guess.push([b, r]);
      }
      if (!btn && guess.length) {
        var best = null, bestY = -1;
        for (var g = 0; g < guess.length; g++) {
          if (guess[g][1].top > bestY) { bestY = guess[g][1].top; best = guess[g][0]; }
        }
        btn = best;
      }
      if (btn) btn.classList.add('qx-send');
    }
    if (btn) {
      btn.click();
      return true;
    }
    var el = inputBox();
    if (el) {
      el.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', code: 'Enter', keyCode: 13, which: 13, bubbles: true }));
      return true;
    }
    return false;
  };

  Q.dom = function () {
    var box = inputBox();
    return {
      input: box ? (box.tagName + '.' + box.className) : null,
      bubbles: document.querySelectorAll('.qx-bubble').length,
      url: location.href
    };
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
      errors: (window.__qxErrors || []).slice(0, 10),
      ua: navigator.userAgent
    }, null, 1);
  };

  window.qixia = Q;
  styleNode();
  tagBubbles();

  if (window.MutationObserver) {
    observer = new MutationObserver(function () { scheduleTag(); });
    observer.observe(document.body, { childList: true, subtree: true });
  }
})();
"""#
}
