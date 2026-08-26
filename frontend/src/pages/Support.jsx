import { useT } from '../i18n/index.jsx';
import { SUPPORT_EMAIL, LEGAL_EMAIL } from '../config.js';

export function Support() {
  const { t } = useT();

  return (
    <article className="legal">
      <h1>{t.support.title}</h1>
      <p className="legal-intro">{t.support.intro}</p>

      <section className="support-card">
        <h2>{t.support.contactTitle}</h2>
        <p>{t.support.contactBody}</p>
        <a className="support-mail" href={`mailto:${SUPPORT_EMAIL}`}>
          {SUPPORT_EMAIL}
        </a>
      </section>

      <section>
        <h2>{t.support.faqTitle}</h2>
        {t.support.faq.map((item) => (
          <details key={item.q} className="faq">
            <summary>{item.q}</summary>
            <p>{item.a}</p>
          </details>
        ))}
      </section>

      <section id="copyright">
        <h2>{t.support.copyrightTitle}</h2>
        <p>{t.support.copyrightBody}</p>
        <a className="support-mail" href={`mailto:${LEGAL_EMAIL}`}>
          {LEGAL_EMAIL}
        </a>
      </section>
    </article>
  );
}
