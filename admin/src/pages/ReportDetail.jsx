import { useCallback, useEffect, useState } from 'react'
import { Link, useParams } from 'react-router-dom'
import { api } from '../api.js'
import { StatusBadge, fmtDate } from '../ui.jsx'
import { REASONS, TARGETS } from './Reports.jsx'
import { useLightbox } from '../components/lightbox.jsx'

export default function ReportDetail() {
  const { id } = useParams()
  const lb = useLightbox()
  const [detail, setDetail] = useState(null)
  const [error, setError] = useState('')
  const [note, setNote] = useState('')
  const [busy, setBusy] = useState(false)

  const load = useCallback(() => {
    api('/reports/' + id).then(setDetail).catch((e) => setError(e.message))
  }, [id])

  useEffect(load, [load])

  async function resolve(actionTaken) {
    setBusy(true)
    try {
      await api('/reports/' + id + '/resolve', {
        method: 'POST',
        body: JSON.stringify({ actionTaken, resolutionNote: note.trim() || null }),
      })
      setNote('')
      load()
    } catch (e) {
      setError(e.message)
    } finally {
      setBusy(false)
    }
  }

  if (error) return <p className="error-note">{error}</p>
  if (!detail) return <p className="muted">Yükleniyor…</p>

  const r = detail.report
  const c = detail.content
  const isOpen = r.status === 'Open'

  return (
    <>
      <div className="crumb"><Link to="/reports">Raporlar</Link> / ticket</div>
      <h2>{TARGETS[r.targetType] ?? r.targetType} Raporu{' '}
        <StatusBadge status={r.status} /></h2>

      <div className="detail-grid">
        <div>
          <div className="card pad">
            <h4>Şikâyet edilen içerik</h4>
            {!c.targetExists && (
              <p className="muted">
                İçerik artık yok — silinmiş veya kaldırılmış.
                {detail.contentSnapshot && ' Şikâyet anındaki hali aşağıda.'}
              </p>
            )}

            {c.message && (
              <>
                <p className="muted">
                  Konuşma bağlamı — şikâyet edilen satır kırmızı çerçeveli,{' '}
                  gönderen @{c.message.senderUsername}:
                </p>
                <div className="card" style={{ boxShadow: 'none', border: '1px solid var(--line)' }}>
                  <div className="chat-scroll" style={{ maxHeight: 380 }}>
                    {c.messageContext.map((m) => (
                      <div key={m.id}
                        className={'bubble ' +
                          (m.senderId === c.message.senderId ? 'mine' : 'theirs') +
                          (m.isDeleted ? ' gone' : '') +
                          (m.id === c.message.id ? ' highlight' : '')}>
                        {m.isDeleted && !m.text ? '(silinmiş mesaj)' : m.text}
                        {m.media?.directUrl && (
                          <img className="zoomable" src={m.media.directUrl} alt=""
                            onClick={lb.show(m.media.directUrl)} />
                        )}
                        <span className="stamp">@{m.senderUsername} · {fmtDate(m.createdAt)}</span>
                      </div>
                    ))}
                  </div>
                </div>
              </>
            )}

            {c.giftbox && (
              <>
                {c.giftbox.photoUrls.length > 0 && (
                  <div className="photo-grid">
                    {c.giftbox.photoUrls.map((url, i) => (
                      <img key={url} className="zoomable" src={url} alt=""
                        onClick={lb.show(c.giftbox.photoUrls, i)} />
                    ))}
                  </div>
                )}
                {c.giftbox.giftbox.caption && <p>{c.giftbox.giftbox.caption}</p>}
                <p><Link to={'/giftboxes/' + r.targetId}>GiftBox detayına git →</Link></p>
              </>
            )}

            {c.post && (
              <>
                {c.post.photoUrls.length > 0 && (
                  <div className="photo-grid">
                    {c.post.photoUrls.map((url, i) => (
                      <img key={url} className="zoomable" src={url} alt=""
                        onClick={lb.show(c.post.photoUrls, i)} />
                    ))}
                  </div>
                )}
                {c.post.caption && <p>{c.post.caption}</p>}
                <p className="muted">Gönderi durumu: {c.post.status} · {c.post.likeCount} beğeni</p>
              </>
            )}

            {c.user && (
              <p>
                Şikâyet edilen profil:{' '}
                <Link to={'/users/' + c.user.id}>@{c.user.username}</Link>
                {' '}({c.user.displayName})
              </p>
            )}

            {detail.contentSnapshot && (
              <div className="section-gap">
                <h4>Şikâyet anındaki metin</h4>
                <div className="snapshot">{detail.contentSnapshot}</div>
              </div>
            )}
          </div>
        </div>

        <div>
          <div className="card pad">
            <h4>Rapor</h4>
            <dl className="kv">
              <dt>Neden</dt><dd>{REASONS[r.reason] ?? r.reason}</dd>
              {r.note && <><dt>Şikâyetçi notu</dt><dd>{r.note}</dd></>}
              <dt>Bildiren</dt><dd>@{r.reporterUsername}</dd>
              {r.targetOwnerUsername && (
                <>
                  <dt>İçerik sahibi</dt>
                  <dd><Link to={'/users/' + r.targetOwnerId}>@{r.targetOwnerUsername}</Link></dd>
                </>
              )}
              <dt>Tarih</dt><dd>{fmtDate(r.createdAt)}</dd>
            </dl>
          </div>

          <div className="card pad section-gap">
            <h4>{isOpen ? 'Çözüm' : 'Çözüldü'}</h4>
            {isOpen ? (
              <div className="compose">
                <textarea placeholder="Ne yapıldı? (denetim kaydına ve ticket'a yazılır)"
                  value={note} onChange={(e) => setNote(e.target.value)}
                  maxLength={500} style={{ minHeight: 80 }} />
                <div className="mail-note" style={{ marginBottom: 10 }}>
                  ✉️ Kapatınca @{r.reporterUsername} kullanıcısına sonucu
                  bildiren bir e-posta gönderilir (bu not gönderilmez).
                </div>
                <div style={{ display: 'flex', gap: 10, justifyContent: 'flex-end' }}>
                  <button className="btn quiet" disabled={busy}
                    onClick={() => resolve(false)}>Yoksay</button>
                  <button className="btn" disabled={busy}
                    onClick={() => resolve(true)}>İşlem Yapıldı</button>
                </div>
              </div>
            ) : (
              <dl className="kv">
                <dt>Sonuç</dt><dd><StatusBadge status={r.status} /></dd>
                {detail.resolutionNote && <><dt>Not</dt><dd>{detail.resolutionNote}</dd></>}
                {detail.resolvedByAdminUsername && (
                  <><dt>Kapatan</dt><dd>{detail.resolvedByAdminUsername}</dd></>
                )}
                {detail.resolvedAt && <><dt>Tarih</dt><dd>{fmtDate(detail.resolvedAt)}</dd></>}
              </dl>
            )}
          </div>
        </div>
      </div>
      {lb.element}
    </>
  )
}
