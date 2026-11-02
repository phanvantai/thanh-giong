// Song ngữ cho trang tĩnh: mọi khối có class "vi" hoặc "en"; html[data-lang] ẩn bản còn lại (site.css).
// Chọn ngôn ngữ: ?lang= → lựa chọn đã lưu → ngôn ngữ trình duyệt (vi… → vi, còn lại → en).
// Ảnh dùng chung đổi alt theo data-alt-vi / data-alt-en. Không gửi gì ra ngoài, không cookie.
(function () {
  var LANGS = ["vi", "en"];
  var KEY = "llq.lang";
  var root = document.documentElement;

  function pick() {
    var p = new URLSearchParams(location.search).get("lang");
    if (LANGS.indexOf(p) >= 0) return p;
    try { var s = localStorage.getItem(KEY); if (LANGS.indexOf(s) >= 0) return s; } catch (e) {}
    return /^vi\b/i.test(navigator.language || "") ? "vi" : "en";
  }

  function apply(lang) {
    root.setAttribute("data-lang", lang);
    root.lang = lang;
    var t = root.getAttribute("data-title-" + lang);
    if (t) document.title = t;
    var d = root.getAttribute("data-desc-" + lang);
    var m = document.querySelector('meta[name="description"]');
    if (d && m) m.setAttribute("content", d);
    var imgs = document.querySelectorAll("[data-alt-" + lang + "]");
    for (var i = 0; i < imgs.length; i++) imgs[i].alt = imgs[i].getAttribute("data-alt-" + lang);
    var btns = document.querySelectorAll(".lang button");
    for (var j = 0; j < btns.length; j++) btns[j].setAttribute("aria-pressed", btns[j].getAttribute("data-set") === lang ? "true" : "false");
  }

  apply(pick());

  document.addEventListener("DOMContentLoaded", function () {
    apply(root.getAttribute("data-lang") || "vi");
    var btns = document.querySelectorAll(".lang button");
    for (var i = 0; i < btns.length; i++) {
      btns[i].addEventListener("click", function () {
        var l = this.getAttribute("data-set");
        try { localStorage.setItem(KEY, l); } catch (e) {}
        apply(l);
      });
    }
  });
})();

// Nút "Tôi muốn chơi": gửi một lượt đếm (POST /api/quan-tam, không kèm gì định danh; máy chủ không ghi IP),
// rồi hỏi tuỳ chọn Android / iPhone. Trình duyệt nhớ đã bấm (localStorage) để một người không bị đếm hai lần.
(function () {
  var K1 = "llq.quanTam", K2 = "llq.quanTamMay";
  function get(k) { try { return localStorage.getItem(k); } catch (e) { return null; } }
  function set(k, v) { try { localStorage.setItem(k, v); } catch (e) {} }
  function gui(q) {
    var url = "/api/quan-tam?" + q + "&lang=" + (document.documentElement.getAttribute("data-lang") || "vi");
    try { fetch(url, { method: "POST", keepalive: true }).catch(function () {}); } catch (e) {}
  }
  // Nút có data-may-co-dinh (vd. "ios" khi Android đã lên Play): một lần bấm gửi cả bước 1 và bước 2 với máy đó,
  // không hỏi chọn máy; nhớ riêng theo khóa K3 + máy để người đã bấm nút cũ vẫn bấm được nút này.
  var K3 = "llq.quanTamCho.";
  function ve() {
    var da = get(K1), may = get(K2);
    var ws = document.querySelectorAll("[data-quan-tam]");
    for (var i = 0; i < ws.length; i++) {
      var w = ws[i];
      var co = w.getAttribute("data-may-co-dinh");
      if (co) {
        var xong = !!get(K3 + co);
        w.querySelector(".qt-nut").hidden = xong;
        w.querySelector(".qt-may").hidden = true;
        w.querySelector(".qt-xong").hidden = !xong;
        continue;
      }
      w.querySelector(".qt-nut").hidden = !!da;
      w.querySelector(".qt-may").hidden = !da || !!may;
      w.querySelector(".qt-xong").hidden = !may;
    }
  }
  document.addEventListener("DOMContentLoaded", function () {
    var ws = document.querySelectorAll("[data-quan-tam]");
    for (var i = 0; i < ws.length; i++) {
      (function (w) {
        var src = w.getAttribute("data-src") || "";
        var live = w.querySelector(".sr-live");
        var co = w.getAttribute("data-may-co-dinh");
        w.querySelector(".qt-nut").addEventListener("click", function () {
          if (co) {
            if (!get(K3 + co)) { gui("b=1&src=" + src); gui("b=2&may=" + co + "&src=" + src); }
            set(K3 + co, "1"); ve();
            live.textContent = document.documentElement.lang === "en" ? "Got it, thank you." : "Đã ghi nhận, cảm ơn bạn.";
            return;
          }
          if (!get(K1)) gui("b=1&src=" + src);
          set(K1, "1"); ve();
          var b = w.querySelector(".qt-chon button"); if (b) b.focus();
          live.textContent = document.documentElement.lang === "en" ? "Got it, thank you." : "Đã ghi nhận, cảm ơn bạn.";
        });
        var ch = w.querySelectorAll("[data-may]");
        for (var j = 0; j < ch.length; j++) {
          ch[j].addEventListener("click", function () {
            var m = this.getAttribute("data-may");
            if (!get(K2)) gui("b=2&may=" + m + "&src=" + src);
            set(K2, m); ve();
          });
        }
      })(ws[i]);
    }
    ve();
  });
})();
