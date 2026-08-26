import { useT } from '../i18n/index.jsx';
import { StoreBadges } from '../components/StoreBadges.jsx';

const ICONS = {
  map: (
    <path d="M12 2C8.1 2 5 5.1 5 9c0 5.2 7 13 7 13s7-7.8 7-13c0-3.9-3.1-7-7-7zm0 9.5A2.5 2.5 0 1 1 12 6.5a2.5 2.5 0 0 1 0 5z" />
  ),
  discover: (
    <path d="M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20zm4.6 5.4-2.3 6.9-6.9 2.3 2.3-6.9 6.9-2.3zM12 13a1 1 0 1 1 0-2 1 1 0 0 1 0 2z" />
  ),
  chat: (
    <path d="M20 2H4a2 2 0 0 0-2 2v18l4-4h14a2 2 0 0 0 2-2V4a2 2 0 0 0-2-2zM7 9h10v2H7V9z" />
  ),
  coin: (
    <path d="M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20zm1 15h-2v-1.1c-1.5-.2-2.7-.9-3.4-1.9l1.6-1.3c.5.7 1.4 1.3 2.8 1.3 1.1 0 1.9-.4 1.9-1.2 0-.7-.6-1-2.2-1.5-1.8-.5-3.6-1.1-3.6-3.2 0-1.6 1.2-2.7 2.9-3V4h2v1.1c1.2.2 2.2.8 2.9 1.7l-1.6 1.3c-.5-.6-1.2-1-2.2-1-1 0-1.7.4-1.7 1.1 0 .8.7 1 2.3 1.5 1.8.5 3.5 1.2 3.5 3.2 0 1.6-1.1 2.8-3.2 3.1V17z" />
  ),
  premium: (
    <path d="M12 2 8.9 8.3 2 9.3l5 4.9L5.8 21 12 17.8 18.2 21 17 14.2l5-4.9-6.9-1L12 2z" />
  ),
  shield: (
    <path d="M12 1 3 5v6c0 5.6 3.8 10.7 9 12 5.2-1.3 9-6.4 9-12V5l-9-4zm-1.4 15.4-3.5-3.5 1.4-1.4 2.1 2.1 5-5 1.4 1.4-6.4 6.4z" />
  ),
};

export function Home() {
  const { t } = useT();

  return (
    <>
      <section className="hero">
        <span className="hero-badge">{t.hero.badge}</span>
        <h1>{t.hero.title}</h1>
        <p>{t.hero.sub}</p>
        <StoreBadges />
        <div className="hero-glow" aria-hidden="true" />
      </section>

      <section className="section">
        <h2>{t.features.title}</h2>
        <div className="cards">
          {t.features.items.map((item) => (
            <article key={item.title} className="card">
              <svg viewBox="0 0 24 24" width="26" height="26" aria-hidden="true">
                {ICONS[item.icon]}
              </svg>
              <h3>{item.title}</h3>
              <p>{item.body}</p>
            </article>
          ))}
        </div>
      </section>

      <section className="section">
        <h2>{t.how.title}</h2>
        <ol className="steps">
          {t.how.steps.map((step, index) => (
            <li key={step.title}>
              <span className="step-n">{index + 1}</span>
              <div>
                <h3>{step.title}</h3>
                <p>{step.body}</p>
              </div>
            </li>
          ))}
        </ol>
      </section>

      <section className="section cta">
        <h2>{t.hero.title}</h2>
        <StoreBadges />
      </section>
    </>
  );
}
