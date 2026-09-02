import { useCallback, useEffect, useRef, useState } from 'react'
import { Link, useNavigate, useParams, useSearchParams } from 'react-router-dom'
import { api } from '../api.js'
import { Empty, Pager, StatusBadge, fmtDate } from '../ui.jsx'
import BanModal from '../components/ban_modal.jsx'
import { useLightbox } from '../components/lightbox.jsx'

const TABS = [
  ['giftboxes', "GiftBox'lar"],
  ['posts', 'Gönderiler'],
  ['messages', 'Mesajlar'],
  ['friends', 'Arkadaşlar'],
  ['history', 'Geçmiş'],
]

export default function UserDetail() {
  const { id } = useParams()
  const [params, setParams] = useSearchParams()
  const tab = params.get('tab') ?? 'giftboxes'
  const [detail, setDetail] = useState(null)
  const [error, setError] = useState('')
  const [banOpen, setBanOpen] = useState(false)

  const load = useCallback(() => {
    api('/users/' + id).then(setDetail).catch((e) => setError(e.message))
  }, [id])

  useEffect(load, [load])

  async function unban() {
    if (!window.confirm('Yasak kaldırılsın mı?')) return
    try {
      await api('/users/' + id + '/unban', { method: 'POST' })
      load()
    } catch (e) {
      setError(e.message)
    }
  }

  if (error) return <p className="error-note">{error}</p>
  if (!detail) return <p className="muted">Yükleniyor…</p>

  const u = detail.user

  return (
    <>
      <div className="crumb"><Link to="/users">Kullanıcılar</Link> / @{u.username}</div>
      <div className="profile-card">
        {u.avatar?.directUrl
          ? <img className="avatar-lg" src={u.avatar.directUrl} alt="" />
          : <div className="avatar-lg" />}
        <div style={{ flex: 1, minWidth: 220 }}>
          <h3>{u.displayName}{' '}
            {u.isPremium && <span className="pill-badge blue">Premium</span>}{' '}
            <StatusBadge status={u.status} isDeleted={u.isDeleted} />
          </h3>
          <div className="muted">@{u.username} · {detail.provider === 'APPLE' ? 'Apple' : 'Google'} ile giriş</div>
          <div className="meta">
            {u.email ?? 'e-posta yok'} · {u.giftCoins} GiftCoin ·
            kayıt {fmtDate(u.createdAt)}
            {u.gender ? ' · ' + u.gender : ''}
          </div>
          {u.banReason && (
            <div className="meta" style={{ color: 'var(--danger)' }}>
              Yasak gerekçesi: {u.banReason} ({fmtDate(u.bannedAt)})
            </div>
          )}
          <div className="counter-row">
            <div className="c"><div className="n">{detail.giftboxCount}</div><div className="l">GiftBox</div></div>
            <div className="c"><div className="n">{detail.postCount}</div><div className="l">Gönderi</div></div>
            <div className="c"><div className="n">{detail.friendCount}</div><div className="l">Arkadaş</div></div>
            <div className="c"><div className="n">{detail.timesReported}</div><div className="l">Rapor edilme</div></div>
          </div>
        </div>
        <div onClick={(e) => e.stopPropagation()}>
          {!u.isDeleted && (u.status === 'Banned'
            ? <button className="btn quiet" onClick={unban}>Yasağı Kaldır</button>
            : <button className="btn danger" onClick={() => setBanOpen(true)}>Yasakla</button>)}
        </div>
      </div>

      <div className="detail-tabs">
        {TABS.map(([key, label]) => (
          <button key={key} className={'tab' + (tab === key ? ' on' : '')}
            onClick={() => setParams({ tab: key })}>
            {label}
          </button>
        ))}
      </div>

      {tab === 'giftboxes' && <UserGiftboxes id={id} />}
      {tab === 'posts' && <UserPosts id={id} />}
      {tab === 'messages' && <UserMessages id={id} username={u.username} />}
      {tab === 'friends' && <UserFriends id={id} />}
      {tab === 'history' && <UserHistory id={id} />}

      {banOpen && (
        <BanModal user={u}
          onClose={() => setBanOpen(false)}
          onDone={() => { setBanOpen(false); load() }}
          onError={setError} />
      )}
    </>
  )
}

function UserGiftboxes({ id }) {
  const navigate = useNavigate()
  const [page, setPage] = useState(1)
  const [data, setData] = useState(null)

  useEffect(() => {
    api(`/users/${id}/giftboxes?page=${page}`).then(setData).catch(() => {})
  }, [id, page])

  if (!data) return <p className="muted">Yükleniyor…</p>
  if (data.giftboxes.length === 0) return <div className="card"><Empty>GiftBox yok.</Empty></div>

  return (
    <>
      <div className="card">
        <table>
          <thead>
            <tr><th></th><th>Açıklama</th><th>Şehir</th><th>Durum</th><th>Görüntülenme</th><th>Bırakıldı</th></tr>
          </thead>
          <tbody>
            {data.giftboxes.map((g) => (
              <tr key={g.id} className="row-link" onClick={() => navigate('/giftboxes/' + g.id)}>
                <td>{g.photoUrl ? <img className="thumb" src={g.photoUrl} alt="" loading="lazy" /> : <div className="thumb" />}</td>
                <td style={{ maxWidth: 260 }}>{g.caption || <span className="muted">—</span>}</td>
                <td className="muted">{g.city ?? '—'}</td>
                <td><StatusBadge status={g.status} /></td>
                <td>{g.views}</td>
                <td className="muted">{fmtDate(g.createdAt)}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <Pager page={data.page} total={data.total} pageSize={data.pageSize} onPage={setPage} />
    </>
  )
}

function UserPosts({ id }) {
  const lb = useLightbox()
  const [page, setPage] = useState(1)
  const [data, setData] = useState(null)

  useEffect(() => {
    api(`/users/${id}/posts?page=${page}`).then(setData).catch(() => {})
  }, [id, page])

  if (!data) return <p className="muted">Yükleniyor…</p>
  if (data.posts.length === 0) return <div className="card"><Empty>Gönderi yok.</Empty></div>

  return (
    <>
      <div className="card">
        <table>
          <thead>
            <tr><th>Fotoğraflar</th><th>Açıklama</th><th>Durum</th><th>Beğeni</th><th>Tarih</th></tr>
          </thead>
          <tbody>
            {data.posts.map((p) => (
              <tr key={p.id}>
                <td>
                  <div style={{ display: 'flex', gap: 6 }}>
                    {p.photoUrls.slice(0, 3).map((url, i) => (
                      <img key={url} className="thumb zoomable" src={url} alt=""
                        loading="lazy" onClick={lb.show(p.photoUrls, i)} />
                    ))}
                    {p.photoUrls.length > 3 && (
                      <button className="btn quiet small"
                        onClick={lb.show(p.photoUrls, 3)}>
                        +{p.photoUrls.length - 3}
                      </button>
                    )}
                    {p.photoUrls.length === 0 && <div className="thumb" />}
                  </div>
                </td>
                <td style={{ maxWidth: 280 }}>{p.caption || <span className="muted">—</span>}</td>
                <td><StatusBadge status={p.status} /></td>
                <td>{p.likeCount}</td>
                <td className="muted">{fmtDate(p.createdAt)}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <Pager page={data.page} total={data.total} pageSize={data.pageSize} onPage={setPage} />
      {lb.element}
    </>
  )
}

function UserFriends({ id }) {
  const navigate = useNavigate()
  const [page, setPage] = useState(1)
  const [data, setData] = useState(null)

  useEffect(() => {
    api(`/users/${id}/friends?page=${page}`).then(setData).catch(() => {})
  }, [id, page])

  if (!data) return <p className="muted">Yükleniyor…</p>
  if (data.friends.length === 0) {
    return <div className="card"><Empty>Arkadaşı yok.</Empty></div>
  }

  return (
    <>
      <div className="card">
        <table>
          <thead>
            <tr><th></th><th>Arkadaş</th><th>Durum</th><th>Arkadaşlık tarihi</th></tr>
          </thead>
          <tbody>
            {data.friends.map((f) => (
              <tr key={f.userId} className="row-link"
                onClick={() => navigate('/users/' + f.userId)}>
                <td>{f.avatar?.directUrl
                  ? <img className="avatar" src={f.avatar.directUrl} alt="" />
                  : <div className="avatar" />}</td>
                <td>
                  <div>{f.displayName}</div>
                  <div className="muted">@{f.username}</div>
                </td>
                <td><StatusBadge status={f.status} isDeleted={f.isDeleted} /></td>
                <td className="muted">{fmtDate(f.since)}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <Pager page={data.page} total={data.total} pageSize={data.pageSize} onPage={setPage} />
    </>
  )
}

export function ChatView({ conversationId, subjectId, highlightId }) {
  const lb = useLightbox()
  const [messages, setMessages] = useState(null)
  const [cursor, setCursor] = useState(null)
  const [loadingMore, setLoadingMore] = useState(false)
  const scrollRef = useRef(null)

  useEffect(() => {
    setMessages(null)
    api(`/conversations/${conversationId}/messages?limit=50`)
      .then((page) => {
        // Sunucu en yeniden eskiye verir; balonlar eskiden yeniye dizilir.
        setMessages([...page.messages].reverse())
        setCursor(page.nextCursor)
        requestAnimationFrame(() => {
          const el = scrollRef.current
          if (el) el.scrollTop = el.scrollHeight
        })
      })
      .catch(() => setMessages([]))
  }, [conversationId])

  async function older() {
    if (!cursor || loadingMore) return
    setLoadingMore(true)
    try {
      const page = await api(
        `/conversations/${conversationId}/messages?limit=50&before=${cursor}`)
      setMessages((m) => [...[...page.messages].reverse(), ...m])
      setCursor(page.nextCursor)
    } finally {
      setLoadingMore(false)
    }
  }

  if (!messages) return <div className="chat-empty">Yükleniyor…</div>
  if (messages.length === 0) return <div className="chat-empty">Mesaj yok.</div>

  return (
    <div className="chat-scroll" ref={scrollRef}>
      {cursor && (
        <button className="btn quiet small" style={{ alignSelf: 'center' }}
          disabled={loadingMore} onClick={older}>
          {loadingMore ? 'Yükleniyor…' : 'Daha eski mesajlar'}
        </button>
      )}
      {messages.map((m) => (
        <div key={m.id}
          className={'bubble ' + (m.senderId === subjectId ? 'mine' : 'theirs') +
            (m.isDeleted ? ' gone' : '') +
            (m.id === highlightId ? ' highlight' : '')}>
          {m.isDeleted && !m.text ? '(silinmiş mesaj)' : m.text}
          {m.isDeleted && m.text ? ' · silinmiş' : ''}
          {m.media?.directUrl && (
            <img className="zoomable" src={m.media.directUrl} alt=""
              onClick={lb.show(m.media.directUrl)} />
          )}
          <span className="stamp">@{m.senderUsername} · {fmtDate(m.createdAt)}</span>
        </div>
      ))}
      {lb.element}
    </div>
  )
}

function UserMessages({ id, username }) {
  const [page, setPage] = useState(1)
  const [data, setData] = useState(null)
  const [selected, setSelected] = useState(null)

  useEffect(() => {
    api(`/users/${id}/conversations?page=${page}`)
      .then((d) => {
        setData(d)
        if (!selected && d.conversations.length > 0) {
          setSelected(d.conversations[0].id)
        }
      })
      .catch(() => {})
  }, [id, page]) // eslint-disable-line react-hooks/exhaustive-deps

  if (!data) return <p className="muted">Yükleniyor…</p>
  if (data.conversations.length === 0) {
    return <div className="card"><Empty>Hiç konuşması yok.</Empty></div>
  }

  return (
    <div className="chat-layout">
      <div className="card conv-list">
        {data.conversations.map((c) => (
          <div key={c.id}
            className={'conv-item' + (selected === c.id ? ' on' : '')}
            onClick={() => setSelected(c.id)}>
            {c.otherAvatar?.directUrl
              ? <img className="avatar" src={c.otherAvatar.directUrl} alt="" />
              : <div className="avatar" />}
            <div style={{ minWidth: 0 }}>
              <div>{c.otherDisplayName || '@' + c.otherUsername}</div>
              <div className="last">{c.lastMessageText ?? '📷 görsel'} · {c.messageCount} mesaj</div>
            </div>
          </div>
        ))}
        <Pager page={data.page} total={data.total} pageSize={data.pageSize} onPage={setPage} />
      </div>
      <div className="card chat-pane">
        {selected
          ? <ChatView conversationId={selected} subjectId={id} />
          : <div className="chat-empty">Bir konuşma seç.</div>}
      </div>
    </div>
  )
}

function UserHistory({ id }) {
  const [rows, setRows] = useState(null)

  useEffect(() => {
    api(`/users/${id}/history`).then(setRows).catch(() => setRows([]))
  }, [id])

  if (!rows) return <p className="muted">Yükleniyor…</p>
  if (rows.length === 0) {
    return (
      <div className="card"><Empty>
        Kimlik geçmişi yok. Geçmiş 2 Eylül 2026'dan itibaren tutuluyor —
        o tarihten önceki değişiklikler ve silmeler kayıt altında değil.
      </Empty></div>
    )
  }

  return (
    <div className="card pad">
      <ul className="timeline">
        {rows.map((r) => (
          <li key={r.id}>
            <div>
              <strong>@{r.username}</strong> · {r.displayName}
              {' '}<span className="pill-badge gray">
                {r.reason === 'delete' ? 'hesap silindi' : 'kullanıcı adı değişti'}
              </span>
            </div>
            <div className="muted">{r.email}{r.phoneNumber ? ' · ' + r.phoneNumber : ''}</div>
            <div className="muted">{fmtDate(r.createdAt)}</div>
          </li>
        ))}
      </ul>
    </div>
  )
}
