import { createContext, useContext, useMemo } from 'react';
import { useParams, Navigate, useLocation } from 'react-router-dom';
import { tr } from './tr.js';
import { en } from './en.js';

// Hand-rolled rather than a library, on purpose. The site has two languages,
// no plurals worth automating and no lazy loading worth configuring; an i18n
// framework here would be more code than the dictionaries it manages. The
// dictionary shape is plain nested objects, and adding a language is adding
// one file and one line below.
export const LANGS = { tr, en };
export const DEFAULT_LANG = 'en';

const LangContext = createContext({ lang: DEFAULT_LANG, t: en });

/// The language people most likely read, from the browser.
///
/// Turkish speakers get Turkish; everybody else gets English, which is what
/// "global" means in practice — not thirty half-translated languages, two
/// finished ones and an architecture the third can slot into.
export function detectLang() {
  const wanted = (navigator.languages || [navigator.language || ''])
    .map((code) => (code || '').toLowerCase().split('-')[0]);
  for (const code of wanted) {
    if (LANGS[code]) return code;
  }
  return DEFAULT_LANG;
}

export function LangProvider({ children, lang: chosen }) {
  const { lang: inPath } = useParams();
  const lang = chosen ?? inPath;

  const value = useMemo(
    () => ({
      lang: LANGS[lang] ? lang : DEFAULT_LANG,
      t: LANGS[lang] ?? LANGS[DEFAULT_LANG],
    }),
    [lang],
  );

  // An unknown language in the *path* is somebody's typo, and the fix is a
  // redirect that keeps the rest of their path.
  //
  // A language the page chose for itself is a different thing entirely, and
  // must never redirect. The invite page lives at /u/<code> with no language
  // segment at all, so `inPath` is undefined there — and this branch used to
  // read that as a typo and send a scanned QR to /tr/<code>, where nothing is
  // routed. The page then said "sayfa bulunamadı" about a code that was
  // perfectly good.
  if (!LANGS[lang] && chosen === undefined) {
    return <RedirectKeepingPath />;
  }

  return <LangContext.Provider value={value}>{children}</LangContext.Provider>;
}

function RedirectKeepingPath() {
  const location = useLocation();
  const rest = location.pathname.split('/').slice(2).join('/');
  return <Navigate to={`/${detectLang()}/${rest}`} replace />;
}

export function useT() {
  return useContext(LangContext);
}
