import React from 'react';
import ReactDOM from 'react-dom/client';
import { createBrowserRouter, RouterProvider, Navigate } from 'react-router-dom';
import { App } from './App.jsx';
import { LangProvider, detectLang } from './i18n/index.jsx';
import { Home } from './pages/Home.jsx';
import { Legal } from './pages/Legal.jsx';
import { Support } from './pages/Support.jsx';
import { Invite } from './pages/Invite.jsx';
import { NotFound } from './pages/NotFound.jsx';
import './styles.css';

// Every real page lives under a language prefix, because the store listings
// need URLs that always come up in a known language — App Store Connect's
// privacy-policy field should point at /en/privacy and mean it. The bare
// paths redirect to whatever the browser reads, so a person typing the domain
// still lands somewhere sensible.
const router = createBrowserRouter([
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
]);

/// The invite page needs the dictionary but not the site chrome: somebody
/// who scanned a QR wants one button, not a nav bar and a footer.
function InviteScreen() {
  return (
    <LangProvider>
      <Invite />
    </LangProvider>
  );
}

function RedirectToLang({ to }) {
  return <Navigate to={`/${detectLang()}/${to}`} replace />;
}

ReactDOM.createRoot(document.getElementById('root')).render(
  <React.StrictMode>
    <RouterProvider router={router} />
  </React.StrictMode>,
);
