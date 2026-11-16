/* Trang giới thiệu Lạc Long Quân: đếm ẩn danh lượt xem trang, mục đã cuộn tới và lượt bấm.
 * (Cùng cách với boolery.taiphanvan.dev: boolery-studio/site/public/tally.js.)
 *
 * Mỗi sự kiện là một POST tới /api/tally trên chính máy chủ này. nginx ghi một dòng gồm thời gian và các
 * trường dưới đây, ngoài ra không gì cả: không IP, không user agent, không cookie, không mã người xem
 * (xem trien-khai-web/nginx.conf; đọc số bằng trien-khai-web/thong_ke.sh).
 *
 *   t  v = xem trang, s = cuộn tới một mục, c = bấm link / nút
 *   p  đường dẫn trang
 *   l  ngôn ngữ trang đang hiển thị (vi / en)
 *   d  m = màn hình cảm ứng, d = máy tính
 *   r  chỉ với lượt xem: đến từ đâu (utm_source, không thì tên miền trang trước;
 *      "-" = gõ thẳng / không rõ, "in" = từ trang khác của chính site này)
 *   x  s: id của mục; c: đích của link (tên miền + đường dẫn với site ngoài, giữ id app của link store)
 *      hoặc nhãn nút, kèm "@<vị trí>" = id, không có thì class cuối, của <section> chứa nó (vd "@hero", "@cta")
 *
 * Không lưu gì trong trình duyệt. tai.html (đích mã QR) tự gửi sự kiện của nó vì chuyển trang ngay lập tức.
 */
(function () {
  if (!navigator.sendBeacon || navigator.webdriver) return;
  if (/^(localhost|127\.|\[::1\])/.test(location.host) || location.protocol === 'file:') return;

  var path = location.pathname.slice(0, 80);
  var device = window.matchMedia && matchMedia('(pointer: coarse)').matches ? 'm' : 'd';

  function clean(s, max) { return encodeURIComponent(String(s || '').slice(0, max)); }

  function send(type, ref, extra) {
    var lang = (document.documentElement.lang || '').slice(0, 2).toLowerCase();
    try {
      navigator.sendBeacon('/api/tally?t=' + type + '&p=' + clean(path, 80) + '&l=' + clean(lang, 2) +
        '&d=' + device + '&r=' + clean(ref, 60) + '&x=' + clean(extra, 120));
    } catch (e) {}
  }

  function source() {
    var m = /[?&]utm_source=([^&#]*)/.exec(location.search);
    if (m && m[1]) { try { return decodeURIComponent(m[1]); } catch (e) { return m[1]; } }
    if (!document.referrer) return '-';
    try {
      var host = new URL(document.referrer).hostname.replace(/^www\./, '');
      return host === location.hostname ? 'in' : host;
    } catch (e) { return '-'; }
  }

  // Vị trí của nút: id của <section> chứa nó, không có thì class cuối (hero, cta, c4 ...: class chung như "sec" đứng trước).
  function where(el) {
    var s = el.closest ? el.closest('section, header, footer, nav') : null;
    if (!s) return '';
    var k = s.classList;
    return s.id || (k && k.length ? k[k.length - 1] : s.tagName.toLowerCase());
  }

  function start() {
    send('v', source(), '');

    if ('IntersectionObserver' in window) {
      var seen = new IntersectionObserver(function (entries) {
        for (var i = 0; i < entries.length; i++) {
          if (!entries[i].isIntersecting) continue;
          seen.unobserve(entries[i].target);
          send('s', '', entries[i].target.id);
        }
      }, { rootMargin: '0px 0px -30% 0px' });   // tính khi đầu mục đã vào hẳn màn hình, mục dài cỡ nào cũng vậy
      var parts = document.querySelectorAll('section[id], footer[id]');
      for (var i = 0; i < parts.length; i++) seen.observe(parts[i]);
    }

    document.addEventListener('click', function (e) {
      var el = e.target && e.target.closest ? e.target.closest('a[href], button') : null;
      if (!el) return;
      var label;
      if (el.tagName === 'A') {
        var url;
        try { url = new URL(el.getAttribute('href'), location.href); } catch (err) { return; }
        if (url.protocol === 'mailto:') label = 'mailto';
        else if (url.hostname !== location.hostname) {
          // Link store chỉ khác nhau ở id app, nên giữ lại id.
          var id = /[?&]id=([^&#]*)/.exec(url.search);
          label = url.hostname.replace(/^www\./, '') + url.pathname + (id ? '?id=' + id[1] : '');
        } else label = (url.pathname === location.pathname ? '' : url.pathname) + url.hash || url.pathname;
      } else {
        label = 'button:' + (el.getAttribute('data-set-lang') || el.getAttribute('data-lang') || el.id ||
          (el.textContent || '').replace(/\s+/g, ' ').trim().slice(0, 40));
      }
      var at = where(el);
      send('c', '', label + (at ? '@' + at : ''));
    }, true);
  }

  // Trang trình duyệt dựng sẵn (prerender) chưa phải lượt xem cho tới khi được hiện ra.
  if (document.prerendering) document.addEventListener('prerenderingchange', start, { once: true });
  else start();
})();
