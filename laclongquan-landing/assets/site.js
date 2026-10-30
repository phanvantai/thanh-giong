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
