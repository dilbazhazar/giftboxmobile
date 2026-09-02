import { NavLink, Outlet } from 'react-router-dom'
import { currentSession, signOut } from './api.js'

const NAV = [
  { to: '/', ico: '◧', label: 'Genel Bakış', end: true },
  { to: '/users', ico: '👤', label: 'Kullanıcılar' },
  { to: '/giftboxes', ico: '🎁', label: "GiftBox'lar" },
  { to: '/reports', ico: '🚩', label: 'Raporlar' },
  { to: '/announcements', ico: '📣', label: 'Duyurular' },
  { to: '/settings', ico: '⚙', label: 'Ayarlar' },
  { to: '/audit', ico: '📜', label: 'Denetim Kaydı' },
]

export default function Layout() {
  const session = currentSession()

  return (
    <div className="shell">
      <aside className="sidebar">
        <div className="brand">
          <img src="/icon.png" alt="" />
          <span>GiftBox Yönetim</span>
        </div>
        {NAV.map((n) => (
          <NavLink key={n.to} to={n.to} end={n.end}
            className={({ isActive }) => 'nav-item' + (isActive ? ' on' : '')}>
            <span className="ico">{n.ico}</span>
            <span className="lbl">{n.label}</span>
          </NavLink>
        ))}
        <div className="foot">
          <span className="who">{session?.username}</span>
          <button className="btn quiet small" onClick={signOut}>Çıkış</button>
        </div>
      </aside>
      <main className="content">
        <div className="page">
          <Outlet />
        </div>
      </main>
    </div>
  )
}
