import { Link } from 'react-router-dom';
import { useT } from '../i18n/index.jsx';

export function NotFound() {
  const { lang, t } = useT();

  return (
    <article className="legal notfound">
      <h1>{t.notFound.title}</h1>
      <p>{t.notFound.body}</p>
      <Link className="badge" to={`/${lang}`}>
        {t.notFound.home}
      </Link>
    </article>
  );
}
