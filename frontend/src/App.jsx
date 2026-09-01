import { useEffect } from 'react';
import { Outlet, useLocation } from 'react-router-dom';
import { useT } from './i18n/index.jsx';
import { Header } from './components/Header.jsx';
import { Footer } from './components/Footer.jsx';

export function App() {
  const { lang, t } = useT();
  const location = useLocation();

  // An SPA changes pages without telling the document, so the things the
  // document owns are updated by hand: the tab title, the description a
  // search engine quotes, the language screen readers announce — and the
  // scroll position, because arriving at the middle of a legal document is
  // how a back button feels broken.
  useEffect(() => {
    document.documentElement.lang = lang;
    const page = location.pathname.split('/')[2] || '';
    const suffix = {
      privacy: t.privacy.title,
      terms: t.terms.title,
      kvkk: t.kvkk.title,
      support: t.support.title,
    }[page];
    document.title = suffix ? `${suffix} — GiftBox` : t.meta.title;
    document
      .querySelector('meta[name="description"]')
      ?.setAttribute('content', t.meta.description);
    window.scrollTo(0, 0);
  }, [lang, location.pathname, t]);

  return (
    <div className="shell">
      <Header />
      <main>
        <Outlet />
      </main>
      <Footer />
    </div>
  );
}
