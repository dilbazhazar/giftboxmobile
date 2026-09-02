import { useEffect, useState } from 'react'
import { currentSession, onSessionChange, signOut } from './api.js'
import Login from './pages/Login.jsx'
import Dashboard from './pages/Dashboard.jsx'
import Users from './pages/Users.jsx'
import Giftboxes from './pages/Giftboxes.jsx'
import Reports from './pages/Reports.jsx'

const TABS = [
  { key: 'dashboard', label: 'Genel Bakış', view: Dashboard },
  { key: 'users', label: 'Kullanıcılar', view: Users },
  { key: 'giftboxes', label: "GiftBox'lar", view: Giftboxes },
  { key: 'reports', label: 'Raporlar', view: Reports },
]

export default function App() {
  const [session, setSession] = useState(currentSession())
  const [tab, setTab] = useState('dashboard')

  useEffect(() => onSessionChange(setSession), [])

  if (!session) return <Login />

  const View = TABS.find((t) => t.key === tab).view

  return (
    <>
      <header className="topbar">
        <img src="/icon.png" alt="" />
        <span className="brand">GiftBox Yönetim</span>
        {TABS.map((t) => (
          <button key={t.key}
            className={'tab' + (tab === t.key ? ' on' : '')}
            onClick={() => setTab(t.key)}>
            {t.label}
          </button>
        ))}
        <span className="spacer" />
        <span className="who">{session.username}</span>
        <button className="btn quiet small" onClick={signOut}>Çıkış</button>
      </header>
      <main className="page">
        <View />
      </main>
    </>
  )
}
