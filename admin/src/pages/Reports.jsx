import { useCallback, useEffect, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { api } from '../api.js'
import { Empty, Pager, StatusBadge, fmtDate } from '../ui.jsx'
import { useContextMenu } from '../components/context_menu.jsx'

export const REASONS = {
  Spam: 'İstenmeyen içerik',
  Nudity: 'Çıplaklık',
  Harassment: 'Taciz',
  Hate: 'Nefret söylemi',
  Violence: 'Şiddet',
  SelfHarm: 'Kendine zarar',
  Illegal: 'Yasa dışı içerik',
  MisleadingGender: 'Yanıltıcı cinsiyet',
  Copyright: 'Telif ihlali',
  Other: 'Diğer',
}

export const TARGETS = {
  User: 'Kullanıcı',
  Giftbox: 'GiftBox',
  Message: 'Mesaj',
  Post: 'Gönderi',
}

export default function Reports() {
  const navigate = useNavigate()
  const menu = useContextMenu()
  const [open, setOpen] = useState(true)
  const [page, setPage] = useState(1)
  const [data, setData] = useState(null)
  const [error, setError] = useState('')

  const load = useCallback(() => {
    api('/reports?' + new URLSearchParams({ open, page }))
      .then(setData).catch((e) => setError(e.message))
  }, [open, page])

  useEffect(load, [load])

  function itemsFor(r) {
    const items = [
      { label: "Ticket'ı Aç", run: () => navigate('/reports/' + r.id) },
    ]
    if (r.targetOwnerId) {
      items.push({ label: 'İçerik Sahibine Git', run: () => navigate('/users/' + r.targetOwnerId) })
    }
    if (r.targetType === 'Giftbox') {
      items.push({ label: 'İçeriğe Git', run: () => navigate('/giftboxes/' + r.targetId) })
    }
    items.push('-')
    items.push({ label: 'ID Kopyala', run: () => navigator.clipboard.writeText(r.id) })
    return items
  }

  return (
    <>
      <h2>Raporlar</h2>
      <div className="toolbar">
        <button className={'tab' + (open ? ' on' : '')}
          onClick={() => { setOpen(true); setPage(1) }}>Açık</button>
        <button className={'tab' + (!open ? ' on' : '')}
          onClick={() => { setOpen(false); setPage(1) }}>Kapanmış</button>
      </div>
      {error && <p className="error-note">{error}</p>}
      <div className="card">
        <table>
          <thead>
            <tr>
              <th>Hedef</th>
              <th>Neden</th>
              <th>Bildiren</th>
              <th>Tarih</th>
              <th>Durum</th>
            </tr>
          </thead>
          <tbody>
            {data?.reports.map((r) => (
              <tr key={r.id} className="row-link"
                onClick={() => navigate('/reports/' + r.id)}
                onContextMenu={menu.open(itemsFor(r))}>
                <td>
                  <div>{TARGETS[r.targetType] ?? r.targetType}
                    {r.targetOwnerUsername && <span className="muted"> · @{r.targetOwnerUsername}</span>}
                  </div>
                  <div className="mono muted">{r.targetId}</div>
                </td>
                <td>
                  <div>{REASONS[r.reason] ?? r.reason}</div>
                  {r.note && <div className="muted" style={{ maxWidth: 240 }}>{r.note}</div>}
                </td>
                <td className="muted">@{r.reporterUsername}</td>
                <td className="muted">{fmtDate(r.createdAt)}</td>
                <td><StatusBadge status={r.status} /></td>
              </tr>
            ))}
          </tbody>
        </table>
        {data && data.reports.length === 0 && (
          <Empty>{open ? 'Açık rapor yok. 🎉' : 'Kapanmış rapor yok.'}</Empty>
        )}
      </div>
      {data && <Pager page={data.page} total={data.total} pageSize={data.pageSize} onPage={setPage} />}
      {menu.element}
    </>
  )
}
