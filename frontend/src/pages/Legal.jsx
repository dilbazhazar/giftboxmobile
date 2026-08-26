import { useT } from '../i18n/index.jsx';
import {
  COMPANY,
  COMPANY_LOCATION,
  SUPPORT_EMAIL,
  LEGAL_EMAIL,
  LEGAL_UPDATED,
} from '../config.js';

/// Both legal documents, rendered from the dictionaries.
///
/// One renderer rather than two pages, because the two documents are the same
/// shape — a title, a summary, numbered sections — and a shape written twice
/// is a shape that drifts. The text itself lives with the translations, where
/// adding a language adds the documents with it.
///
/// Placeholders like {company} are substituted here rather than baked into the
/// dictionaries, so the identity and the addresses live in exactly one file
/// and a change there reaches every language at once.
export function Legal({ kind }) {
  const { t } = useT();
  const doc = t[kind];

  return (
    <article className="legal">
      <h1>{doc.title}</h1>
      <p className="muted">
        {t.legal.updated}: {LEGAL_UPDATED}
      </p>
      <p className="legal-intro">{fill(doc.intro)}</p>

      <nav className="toc" aria-label={t.legal.tocTitle}>
        <h2>{t.legal.tocTitle}</h2>
        <ul>
          {doc.sections.map((section, index) => (
            <li key={section.h}>
              <a href={`#s${index + 1}`}>{section.h}</a>
            </li>
          ))}
        </ul>
      </nav>

      {doc.sections.map((section, index) => (
        <section key={section.h} id={`s${index + 1}`}>
          <h2>{section.h}</h2>
          {section.ps.map((paragraph) => (
            <p key={paragraph}>{fill(paragraph)}</p>
          ))}
        </section>
      ))}
    </article>
  );
}

function fill(text) {
  // Emails become links; everything else is plain substitution. Done with a
  // split rather than dangerouslySetInnerHTML, because a legal page is the
  // last place to teach the codebase that injecting markup is fine.
  const substituted = text
    .replaceAll('{company}', COMPANY)
    .replaceAll('{location}', COMPANY_LOCATION);

  const parts = substituted.split(/(\{supportEmail\}|\{legalEmail\})/);
  return parts.map((part, index) => {
    if (part === '{supportEmail}') {
      return (
        <a key={index} href={`mailto:${SUPPORT_EMAIL}`}>
          {SUPPORT_EMAIL}
        </a>
      );
    }
    if (part === '{legalEmail}') {
      return (
        <a key={index} href={`mailto:${LEGAL_EMAIL}`}>
          {LEGAL_EMAIL}
        </a>
      );
    }
    return part;
  });
}
