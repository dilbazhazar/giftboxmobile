import { useEffect, useState } from 'react';
import { useParams } from 'react-router-dom';
import { useT } from '../i18n/index.jsx';
import { StoreBadges } from '../components/StoreBadges.jsx';

/// Where a scanned QR code lands.
///
/// The code on somebody's profile encodes this address rather than the app's
/// own `giftbox://` scheme, because a camera pointed at a custom scheme on a
/// phone without the app reports a link it cannot open — a dead end, and the
/// kind App Review opens a rejection for. Pointed here, it always arrives
/// somewhere real.
///
/// What happens next depends on what is installed, and this page does not need
/// to know: it offers the handoff to the app, and if nothing takes it the page
/// is still sitting there with the download buttons.
export function Invite() {
  const { code } = useParams();
  const { t } = useT();
  const [tried, setTried] = useState(false);

  const appLink = `giftbox://friend/${encodeURIComponent(code ?? '')}`;

  useEffect(() => {
    if (!code) return;

    // Attempted once, and quietly. A browser with no handler does nothing
    // visible; one with a handler switches away. Either way the buttons below
    // remain the answer, so this is a shortcut and never the only route.
    const timer = setTimeout(() => {
      window.location.href = appLink;
      setTried(true);
    }, 400);

    return () => clearTimeout(timer);
  }, [appLink, code]);

  return (
    <article className="invite">
      <img src="/icon.png" alt="" width="72" height="72" />
      <h1>{t.invite.title}</h1>
      <p className="muted">{t.invite.body}</p>

      <p className="invite-code" aria-label={t.invite.codeLabel}>
        {code}
      </p>

      <a className="cta" href={appLink}>
        {t.invite.open}
      </a>

      <p className="muted invite-note">
        {tried ? t.invite.notInstalled : t.invite.getIt}
      </p>

      <StoreBadges />
    </article>
  );
}
