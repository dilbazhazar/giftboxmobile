import { useCallback, useEffect, useState } from 'react'
import { api } from '../api.js'
import { Empty, Pager, StatusBadge, fmtDate } from '../ui.jsx'

export default function Users() {
  const [q, setQ] = useState('')
  const [page, setPage] = useState(1)
  const [data, setData] = useState(null)
  const [error, setError] = useState('')
  const [banTarget, setBanTarget] = useState(null)

  const load = useCallback(() => {
    const params = new URLSearchParams({ page })
    if (q.trim()) params.set('q', q.trim())
    api('/users?' + params).then(setData).catch((e) => setError(e.message))
  }, [q, page])

  // Yazarken sunucuyu dövmemek için ufak gecikme.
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

  return (
    <>
      <h2>Kullanıcılar</h2>
      <div className="toolbar">
        <input className="field" placeholder="Kullanıcı adı, isim veya e-posta ara"
          value={q} onChange={(e) => { setQ(e.target.value); setPage(1) }} />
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
              <tr key={u.id}>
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
                <td style={{ textAlign: 'right' }}>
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
    </>
  )
}

function BanModal({ user, onClose, onDone, onError }) {
  const [reason, setReason] = useState('')
  const [busy, setBusy] = useState(false)

  async function ban() {
    setBusy(true)
    try {
      await api('/users/' + user.id + '/ban', {
        method: 'POST',
        body: JSON.stringify({ reason: reason.trim() }),
      })
      onDone()
    } catch (e) {
      onError(e.message)
      onClose()
    }
  }

  return (
    <div className="overlay" onClick={onClose}>
      <div className="modal" onClick={(e) => e.stopPropagation()}>
        <h3>@{user.username} yasaklansın mı?</h3>
        <p className="sub">Hesap kapanır, tüm oturumları düşer.</p>
        <textarea placeholder="Gerekçe (kullanıcıya iletilecek)"
          value={reason} onChange={(e) => setReason(e.target.value)} autoFocus />
        <div className="mail-note">
          ✉️ Gerekçeyi içeren bir e-posta {user.email ?? 'kayıtlı adresine'} gönderilecek.
        </div>
        <div className="row">
          <button className="btn quiet" onClick={onClose}>Vazgeç</button>
          <button className="btn danger" disabled={busy || !reason.trim()} onClick={ban}>
            {busy ? 'Yasaklanıyor…' : 'Yasakla'}
          </button>
        </div>
      </div>
    </div>
  )
}
