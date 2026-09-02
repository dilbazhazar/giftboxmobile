import { Navigate } from 'react-router-dom';
import { App } from './App.jsx';
import { LangProvider, detectLang } from './i18n/index.jsx';
import { Home } from './pages/Home.jsx';
import { Legal } from './pages/Legal.jsx';
import { Support } from './pages/Support.jsx';
import { Invite } from './pages/Invite.jsx';
import { NotFound } from './pages/NotFound.jsx';

/// The route table, in its own file so it can be rendered without a browser.
///
/// It used to live in main.jsx beside `createRoot`, which meant the only way
/// to find out what a URL resolved to was to open one. A scanned QR went to
/// "sayfa bulunamadı" for a perfectly good code and nothing in the repository
/// could have said so.

export const routes = [
  // Outside the language prefix on purpose: it is what a QR code encodes,
  // and a scanned link should be short and should not have to guess which
  // language the scanner reads. The page uses whatever the browser reports.
  { path: '/u/:code', element: <InviteScreen /> },

  { path: '/', element: <RedirectToLang to="" /> },
  { path: '/privacy', element: <RedirectToLang to="privacy" /> },
  { path: '/terms', element: <RedirectToLang to="terms" /> },
  { path: '/kvkk', element: <RedirectToLang to="kvkk" /> },
  { path: '/support', element: <RedirectToLang to="support" /> },
  {
    path: '/:lang',
    element: (
      <LangProvider>
        <App />
      </LangProvider>
    ),
    children: [
      { index: true, element: <Home /> },
      { path: 'privacy', element: <Legal kind="privacy" /> },
      { path: 'terms', element: <Legal kind="terms" /> },
      { path: 'kvkk', element: <Legal kind="kvkk" /> },
      { path: 'support', element: <Support /> },
      { path: '*', element: <NotFound /> },
    ],
  },
];

/// The invite page needs the dictionary but not the site chrome: somebody
/// who scanned a QR wants one button, not a nav bar and a footer.
function InviteScreen() {
  // The language is chosen here rather than read from the path, because there
  // is no language in the path: a QR code should be short, and a person
  // scanning one should not have to have picked a language first.
  return (
    <LangProvider lang={detectLang()}>
      <Invite />
    </LangProvider>
  );
}

function RedirectToLang({ to }) {
  return <Navigate to={`/${detectLang()}/${to}`} replace />;
}

