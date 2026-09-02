import { useCallback, useEffect, useState } from 'react'
import { Link, useNavigate, useParams } from 'react-router-dom'
import { api } from '../api.js'
import { Empty, StatusBadge, fmtDate, liveStatus } from '../ui.jsx'
import { useLightbox } from '../components/lightbox.jsx'

export default function GiftboxDetail() {
  const { id } = useParams()
  const navigate = useNavigate()
  const lb = useLightbox()
  const [detail, setDetail] = useState(null)
  const [error, setError] = useState('')

  const load = useCallback(() => {
    api('/giftboxes/' + id).then(setDetail).catch((e) => setError(e.message))
  }, [id])

  useEffect(load, [load])

  async function remove() {
    const reason = window.prompt('Bu GiftBox kaldırılsın mı?\nGerekçe (isteğe bağlı):')
    if (reason === null) return
    try {
      await api('/giftboxes/' + id + '/remove', {
        method: 'POST',
        body: JSON.stringify({ reason: reason.trim() || null }),
      })
      load()
    } catch (e) {
      setError(e.message)
    }
  }

  if (error) return <p className="error-note">{error}</p>
  if (!detail) return <p className="muted">Yükleniyor…</p>

  const g = detail.giftbox
  const maps = `https://maps.google.com/?q=${detail.latitude},${detail.longitude}`

  return (
    <>
      <div className="crumb"><Link to="/giftboxes">GiftBox'lar</Link> / {g.caption || g.id}</div>
      <h2>GiftBox Detayı</h2>
      <div className="detail-grid">
        <div>
          <div className="card pad">
            <h4>İçerik</h4>
            {detail.photoUrls.length > 0 ? (
              <div className="photo-grid">
                {detail.photoUrls.map((url, i) => (
                  <img key={url} className="zoomable" src={url} alt=""
                    onClick={lb.show(detail.photoUrls, i)} />
                ))}
              </div>
            ) : <p className="muted">Fotoğraf yok.</p>}
            {g.caption && <p>{g.caption}</p>}
          </div>

          <div className="card pad section-gap">
            <h4>Açanlar ({detail.openers.length})</h4>
            {detail.openers.length === 0
              ? <p className="muted">Henüz kimse açmamış.</p>
              : (
                <table>
                  <thead><tr><th></th><th>Kullanıcı</th><th>Açtığı an</th></tr></thead>
                  <tbody>
                    {detail.openers.map((o) => (
                      <tr key={o.userId + o.openedAt} className="row-link"
                        onClick={() => navigate('/users/' + o.userId)}>
                        <td>{o.avatar?.directUrl
                          ? <img className="avatar" src={o.avatar.directUrl} alt="" />
                          : <div className="avatar" />}</td>
                        <td>{o.displayName} <span className="muted">@{o.username}</span></td>
                        <td className="muted">{fmtDate(o.openedAt)}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              )}
          </div>
        </div>

        <div>
          <div className="card pad">
            <h4>Bilgiler</h4>
            <dl className="kv">
              <dt>Durum</dt><dd><StatusBadge status={liveStatus(g)} /></dd>
              <dt>Bırakan</dt>
              <dd><Link to={'/users/' + g.creatorId}>@{g.creatorUsername}</Link></dd>
              <dt>Şehir</dt><dd>{g.city ?? '—'}</dd>
              <dt>Konum</dt>
              <dd>
                {detail.latitude.toFixed(5)}, {detail.longitude.toFixed(5)}
                {' '}<a href={maps} target="_blank" rel="noreferrer">haritada aç ↗</a>
              </dd>
              <dt>Bırakıldı</dt><dd>{fmtDate(g.createdAt)}</dd>
              <dt>Süre bitişi</dt><dd>{fmtDate(g.expiresAt)}</dd>
              <dt>Görüntülenme</dt><dd>{g.views}</dd>
              {detail.creatorGender && <><dt>Cinsiyet</dt><dd>{detail.creatorGender}</dd></>}
            </dl>
            {liveStatus(g) === 'Live' && (
              <div className="section-gap">
                <button className="btn danger" onClick={remove}>Kaldır</button>
              </div>
            )}
          </div>
        </div>
      </div>
      {lb.element}
    </>
  )
}
