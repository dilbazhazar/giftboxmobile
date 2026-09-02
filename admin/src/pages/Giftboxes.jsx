import { useCallback, useEffect, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { api } from '../api.js'
import { Empty, Pager, StatusBadge, fmtDate, liveStatus } from '../ui.jsx'
import { useContextMenu } from '../components/context_menu.jsx'

export default function Giftboxes() {
  const navigate = useNavigate()
  const menu = useContextMenu()
  const [q, setQ] = useState('')
  const [page, setPage] = useState(1)
  const [data, setData] = useState(null)
  const [error, setError] = useState('')

  const load = useCallback(() => {
    const params = new URLSearchParams({ page })
    if (q.trim()) params.set('q', q.trim())
    api('/giftboxes?' + params).then(setData).catch((e) => setError(e.message))
  }, [q, page])

  useEffect(() => {
    const t = setTimeout(load, q ? 300 : 0)
    return () => clearTimeout(t)
  }, [load, q])

  async function remove(box) {
    const reason = window.prompt(
      '"' + (box.caption || box.id) + '" kaldırılsın mı?\nGerekçe (isteğe bağlı):')
    if (reason === null) return
    try {
      await api('/giftboxes/' + box.id + '/remove', {
        method: 'POST',
        body: JSON.stringify({ reason: reason.trim() || null }),
      })
      load()
    } catch (e) {
      setError(e.message)
    }
  }

  function itemsFor(g) {
    const items = [
      { label: 'Detayı Aç', run: () => navigate('/giftboxes/' + g.id) },
      { label: 'Bırakana Git', run: () => navigate('/users/' + g.creatorId) },
      '-',
      { label: 'ID Kopyala', run: () => navigator.clipboard.writeText(g.id) },
    ]
    if (liveStatus(g) === 'Live') {
      items.push('-')
      items.push({ label: 'Kaldır…', danger: true, run: () => remove(g) })
    }
    return items
  }

  return (
    <>
      <h2>GiftBox'lar</h2>
      <div className="toolbar">
        <input className="field" placeholder="Açıklama, şehir veya kullanıcı ara"
          value={q} onChange={(e) => { setQ(e.target.value); setPage(1) }} />
      </div>
      {error && <p className="error-note">{error}</p>}
      <div className="card">
        <table>
          <thead>
            <tr>
              <th></th>
              <th>Açıklama</th>
              <th>Bırakan</th>
              <th>Şehir</th>
              <th>Durum</th>
              <th>Görüntülenme</th>
              <th>Bırakıldı</th>
              <th></th>
            </tr>
          </thead>
          <tbody>
            {data?.giftboxes.map((g) => (
              <tr key={g.id} className="row-link"
                onClick={() => navigate('/giftboxes/' + g.id)}
                onContextMenu={menu.open(itemsFor(g))}>
                <td>
                  {g.photoUrl
                    ? <img className="thumb" src={g.photoUrl} alt="" loading="lazy" />
                    : <div className="thumb" />}
                </td>
                <td style={{ maxWidth: 260 }}>{g.caption || <span className="muted">—</span>}</td>
                <td className="muted">@{g.creatorUsername}</td>
                <td className="muted">{g.city ?? '—'}</td>
                <td><StatusBadge status={liveStatus(g)} /></td>
                <td>{g.views}</td>
                <td className="muted">{fmtDate(g.createdAt)}</td>
                <td style={{ textAlign: 'right' }} onClick={(e) => e.stopPropagation()}>
                  {liveStatus(g) === 'Live' && (
                    <button className="btn danger small" onClick={() => remove(g)}>Kaldır</button>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {data && data.giftboxes.length === 0 && <Empty>Sonuç yok.</Empty>}
      </div>
      {data && <Pager page={data.page} total={data.total} pageSize={data.pageSize} onPage={setPage} />}
      {menu.element}
    </>
  )
}
