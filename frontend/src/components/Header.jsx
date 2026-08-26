import { Link, NavLink, useLocation, useNavigate } from 'react-router-dom';
import { useT, LANGS } from '../i18n/index.jsx';

export function Header() {
  const { lang, t } = useT();
  const location = useLocation();
  const navigate = useNavigate();

  // Switching language keeps the page: somebody reading the Turkish privacy
  // policy who taps EN wants the same policy in English, not the homepage.
  const switchTo = (code) => {
    const rest = location.pathname.split('/').slice(2).join('/');
    navigate(`/${code}/${rest}`);
  };

  return (
    <header className="header">
      <Link to={`/${lang}`} className="brand">
        <img src="/icon.png" alt="" width="34" height="34" />
        <span>GiftBox</span>
      </Link>

      <nav className="nav">
        <NavLink to={`/${lang}/privacy`}>{t.nav.privacy}</NavLink>
        <NavLink to={`/${lang}/terms`}>{t.nav.terms}</NavLink>
        <NavLink to={`/${lang}/support`}>{t.nav.support}</NavLink>
      </nav>

      <div className="lang" role="group" aria-label="Language">
        {Object.values(LANGS).map((entry) => (
          <button
            key={entry.code}
            type="button"
            className={entry.code === lang ? 'lang-on' : ''}
            onClick={() => switchTo(entry.code)}
          >
            {entry.code.toUpperCase()}
          </button>
        ))}
      </div>
    </header>
  );
}
