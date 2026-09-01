import { Link } from 'react-router-dom';
import { useT } from '../i18n/index.jsx';
import { COMPANY, SUPPORT_EMAIL, LEGAL_EMAIL } from '../config.js';

export function Footer() {
  const { lang, t } = useT();

  return (
    <footer className="footer">
      <div className="footer-grid">
        <div>
          <div className="brand brand-footer">
            <img src="/icon.png" alt="" width="28" height="28" />
            <span>GiftBox</span>
          </div>
          <p className="muted">{t.footer.tagline}</p>
        </div>

        <div>
          <h4>{t.footer.legal}</h4>
          <Link to={`/${lang}/privacy`}>{t.nav.privacy}</Link>
          <Link to={`/${lang}/terms`}>{t.nav.terms}</Link>
          <Link to={`/${lang}/kvkk`}>{t.nav.kvkk}</Link>
          <Link to={`/${lang}/support`}>{t.nav.support}</Link>
        </div>

        <div>
          <h4>{t.footer.contact}</h4>
          <a href={`mailto:${SUPPORT_EMAIL}`}>{SUPPORT_EMAIL}</a>
          <a href={`mailto:${LEGAL_EMAIL}`}>{LEGAL_EMAIL}</a>
        </div>
      </div>

      <p className="footer-line muted">
        © {new Date().getFullYear()} {COMPANY}. {t.footer.rights}
      </p>
    </footer>
  );
}
