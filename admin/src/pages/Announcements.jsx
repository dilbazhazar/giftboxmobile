import { useCallback, useEffect, useState } from 'react'
import { api } from '../api.js'
import { Empty, Pager, fmtDate } from '../ui.jsx'

const STATUS = {
  Pending: ['gray', 'Sırada'],
  Sending: ['blue', 'Gönderiliyor'],
  Done: ['active', 'Gönderildi'],
}

export default function Announcements() {
  const [title, setTitle] = useState('')
  const [body, setBody] = useState('')
  const [confirming, setConfirming] = useState(false)
  const [busy, setBusy] = useState(false)
  const [page, setPage] = useState(1)
  const [data, setData] = useState(null)
  const [error, setError] = useState('')

  const load = useCallback(() => {
    api('/announcements?page=' + page).then(setData).catch((e) => setError(e.message))
  }, [page])

  useEffect(load, [load])

  // Sırada/gönderiliyor satır varken sayaçlar canlı aksın.
  useEffect(() => {
    if (!data?.announcements.some((a) => a.status !== 'Done')) return undefined
    const t = setInterval(load, 5000)
    return () => clearInterval(t)
  }, [data, load])

  async function send() {
    setBusy(true)
    setError('')
    try {
      await api('/announcements', {
        method: 'POST',
        body: JSON.stringify({ title: title.trim(), body: body.trim() }),
      })
      setTitle('')
      setBody('')
      setConfirming(false)
      setPage(1)
      load()
    } catch (e) {
      setError(e.message)
      setConfirming(false)
    } finally {
      setBusy(false)
    }
  }

  return (
    <>
      <h2>Duyurular</h2>
      {error && <p className="error-note">{error}</p>}

      <div className="card pad compose" style={{ maxWidth: 640 }}>
        <h4>Yeni duyuru</h4>
        <input className="field" placeholder="Başlık" maxLength={120}
          value={title} onChange={(e) => setTitle(e.target.value)} />
        <textarea placeholder="Duyuru metni" maxLength={500}
          value={body} onChange={(e) => setBody(e.target.value)} />
        <div className="char-note">{title.length}/120 · {body.length}/500</div>
        <div style={{ display: 'flex', justifyContent: 'flex-end', marginTop: 8 }}>
          <button className="btn" disabled={busy || !title.trim() || !body.trim()}
            onClick={() => setConfirming(true)}>
            Gönder
          </button>
        </div>
      </div>

      <h4 style={{ margin: '28px 0 12px', fontSize: 16 }}>Geçmiş</h4>
      <div className="card">
        <table>
          <thead>
            <tr>
              <th>Duyuru</th>
              <th>Durum</th>
              <th>Gönderilen</th>
              <th>Başarısız</th>
              <th>Gönderen</th>
              <th>Tarih</th>
            </tr>
          </thead>
          <tbody>
            {data?.announcements.map((a) => {
              const [cls, label] = STATUS[a.status] ?? ['gray', a.status]
              return (
                <tr key={a.id}>
                  <td style={{ maxWidth: 320 }}>
                    <div>{a.title}</div>
                    <div className="muted">{a.body}</div>
                  </td>
                  <td><span className={'pill-badge ' + cls}>{label}</span></td>
                  <td>{a.status === 'Done' ? a.sentCount : '—'}</td>
                  <td>{a.status === 'Done' ? a.failedCount : '—'}</td>
                  <td className="muted">{a.createdByUsername}</td>
                  <td className="muted">{fmtDate(a.createdAt)}</td>
                </tr>
              )
            })}
          </tbody>
        </table>
        {data && data.announcements.length === 0 && <Empty>Henüz duyuru yok.</Empty>}
      </div>
      {data && <Pager page={data.page} total={data.total} pageSize={data.pageSize} onPage={setPage} />}

      {confirming && (
        <div className="overlay" onClick={() => setConfirming(false)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <h3>Duyuru gönderilsin mi?</h3>
            <p className="sub">Tüm cihazlara bildirim olarak gider. Geri alınamaz.</p>
            <dl className="kv">
              <dt>Başlık</dt><dd>{title}</dd>
              <dt>Metin</dt><dd>{body}</dd>
            </dl>
            <div className="row">
              <button className="btn quiet" onClick={() => setConfirming(false)}>Vazgeç</button>
              <button className="btn" disabled={busy} onClick={send}>
                {busy ? 'Gönderiliyor…' : 'Evet, Gönder'}
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  )
}
