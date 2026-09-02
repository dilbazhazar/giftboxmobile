import { useCallback, useEffect, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { api } from '../api.js'
import { Empty, Pager, StatusBadge, fmtDate } from '../ui.jsx'
import { useContextMenu } from '../components/context_menu.jsx'
import BanModal from '../components/ban_modal.jsx'

const FILTERS = [
  [null, 'Tümü'],
  ['banned', 'Yasaklı'],
  ['deleted', 'Silinmiş'],
]

export default function Users() {
  const navigate = useNavigate()
  const menu = useContextMenu()
  const [q, setQ] = useState('')
  const [filter, setFilter] = useState(null)
  const [page, setPage] = useState(1)
  const [data, setData] = useState(null)
  const [error, setError] = useState('')
  const [banTarget, setBanTarget] = useState(null)

  const load = useCallback(() => {
    const params = new URLSearchParams({ page })
    if (q.trim()) params.set('q', q.trim())
    if (filter) params.set('filter', filter)
    api('/users?' + params).then(setData).catch((e) => setError(e.message))
  }, [q, filter, page])

  useEffect(() => {
    const t = setTimeout(load, q ? 300 : 0)
    return () => clearTimeout(t)
  }, [load, q])

  async function unban(user) {
    if (!window.confirm(user.username + ' hesabının yasağı kaldırılsın mı?')) return
    try {
      await api('/users/' + user.id + '/unban', { method: 'POST' })
      load()
    } catch (e) {
      setError(e.message)
    }
  }

  function itemsFor(u) {
    const items = [
      { label: 'Detayı Aç', run: () => navigate('/users/' + u.id) },
      { label: 'Mesajlarını Gör', run: () => navigate('/users/' + u.id + '?tab=messages') },
      { label: 'Geçmişini Gör', run: () => navigate('/users/' + u.id + '?tab=history') },
      '-',
      { label: 'ID Kopyala', run: () => navigator.clipboard.writeText(u.id) },
    ]
    if (!u.isDeleted) {
      items.push('-')
      items.push(u.status === 'Banned'
        ? { label: 'Yasağı Kaldır', run: () => unban(u) }
        : { label: 'Yasakla…', danger: true, run: () => setBanTarget(u) })
    }
    return items
  }

  return (
    <>
      <h2>Kullanıcılar</h2>
      <div className="toolbar">
        <input className="field" placeholder="Kullanıcı adı, isim veya e-posta ara"
          value={q} onChange={(e) => { setQ(e.target.value); setPage(1) }} />
        {FILTERS.map(([key, label]) => (
          <button key={label}
            className={'tab' + (filter === key ? ' on' : '')}
            onClick={() => { setFilter(key); setPage(1) }}>
            {label}
          </button>
        ))}
      </div>
      {error && <p className="error-note">{error}</p>}
      <div className="card">
        <table>
          <thead>
            <tr>
              <th></th>
              <th>Kullanıcı</th>
              <th>E-posta</th>
              <th>Durum</th>
              <th>GiftCoin</th>
              <th>Kayıt</th>
              <th></th>
            </tr>
          </thead>
          <tbody>
            {data?.users.map((u) => (
              <tr key={u.id} className="row-link"
                onClick={() => navigate('/users/' + u.id)}
                onContextMenu={menu.open(itemsFor(u))}>
                <td>
                  {u.avatar?.directUrl
                    ? <img className="avatar" src={u.avatar.directUrl} alt="" />
                    : <div className="avatar" />}
                </td>
                <td>
                  <div>{u.displayName} {u.isPremium && <span className="pill-badge blue">Premium</span>}</div>
                  <div className="muted">@{u.username}</div>
                </td>
                <td className="muted">{u.email ?? '—'}</td>
                <td>
                  <StatusBadge status={u.status} isDeleted={u.isDeleted} />
                  {u.banReason && (
                    <div className="muted" style={{ marginTop: 4, maxWidth: 220 }}>
                      {u.banReason}
                    </div>
                  )}
                </td>
                <td>{u.giftCoins}</td>
                <td className="muted">{fmtDate(u.createdAt)}</td>
                <td style={{ textAlign: 'right' }} onClick={(e) => e.stopPropagation()}>
                  {!u.isDeleted && (u.status === 'Banned'
                    ? <button className="btn quiet small" onClick={() => unban(u)}>Yasağı Kaldır</button>
                    : <button className="btn danger small" onClick={() => setBanTarget(u)}>Yasakla</button>)}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {data && data.users.length === 0 && <Empty>Sonuç yok.</Empty>}
      </div>
      {data && <Pager page={data.page} total={data.total} pageSize={data.pageSize} onPage={setPage} />}
      {banTarget && (
        <BanModal user={banTarget}
          onClose={() => setBanTarget(null)}
          onDone={() => { setBanTarget(null); load() }}
          onError={setError} />
      )}
      {menu.element}
    </>
  )
}
