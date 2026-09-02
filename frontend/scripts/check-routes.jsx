import { renderToString } from 'react-dom/server';
import { createMemoryRouter, RouterProvider } from 'react-router-dom';
import { routes } from '../src/routes.jsx';

/// What every URL the site promises actually resolves to.
///
/// The scanned-QR page shipped broken twice: once because the route did not
/// exist, and once because the page redirected itself to a language prefix it
/// does not have and landed on "sayfa bulunamadı". Both were invisible from
/// the repository, because the only way to find out what a URL rendered was
/// to open one in a browser.
///
/// This renders the real route table without a browser, so a URL that stops
/// working stops the build instead.
///
///     npm run check:routes

// The page reads navigator.languages to pick a language for itself. Node
// already defines a read-only navigator, so it is described over rather than
// assigned to.
Object.defineProperty(globalThis, 'navigator', {
  value: { languages: ['tr-TR', 'tr'], language: 'tr-TR' },
  configurable: true,
});

async function render(path) {
  const router = createMemoryRouter(routes, { initialEntries: [path] });
  const html = renderToString(<RouterProvider router={router} />);
  // A redirect settles after the first paint, so let the router finish.
  await new Promise((resolve) => setTimeout(resolve, 0));
  const settled = renderToString(<RouterProvider router={router} />);
  return { html: settled || html, at: router.state.location.pathname };
}

const cases = [
  {
    path: '/u/DILBAZ-LSU4',
    // The whole point: a QR code lands here and must find the invite page,
    // not the 404, and must not be sent to a language prefix it never had.
    expect: ['DILBAZ-LSU4', 'GiftBox'],
    forbid: ['Sayfa bulunamadı', 'Page not found'],
    stayAt: '/u/DILBAZ-LSU4',
  },
  { path: '/tr/privacy', expect: ['Gizlilik'], forbid: ['Sayfa bulunamadı'] },
  { path: '/en/privacy', expect: ['Privacy'], forbid: ['Page not found'] },
  { path: '/tr/terms', expect: ['Kullanım'], forbid: ['Sayfa bulunamadı'] },
  { path: '/tr/kvkk', expect: ['KVKK'], forbid: ['Sayfa bulunamadı'] },
  { path: '/tr/support', expect: ['Destek'], forbid: ['Sayfa bulunamadı'] },
  { path: '/tr', expect: ['GiftBox'], forbid: ['Sayfa bulunamadı'] },
];

let failed = 0;

for (const testCase of cases) {
  const { html, at } = await render(testCase.path);

  const missing = (testCase.expect ?? []).filter((s) => !html.includes(s));
  const present = (testCase.forbid ?? []).filter((s) => html.includes(s));
  const moved = testCase.stayAt && at !== testCase.stayAt;

  if (missing.length || present.length || moved) {
    failed += 1;
    console.error(`FAIL ${testCase.path}`);
    if (moved) console.error(`  redirected to ${at}`);
    if (missing.length) console.error(`  missing: ${missing.join(', ')}`);
    if (present.length) console.error(`  should not say: ${present.join(', ')}`);
  } else {
    console.log(`ok   ${testCase.path}`);
  }
}

if (failed) {
  console.error(`\n${failed} route(s) do not resolve as promised.`);
  process.exit(1);
}

console.log(`\n${cases.length} routes resolve as promised.`);
