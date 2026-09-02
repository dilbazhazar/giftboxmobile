import { useEffect, useState } from 'react'
import { api } from '../api.js'

const CARDS = [
  ['totalUsers', 'Toplam kullanıcı'],
  ['activeToday', 'Bugün aktif'],
  ['premiumUsers', 'Premium'],
  ['liveGiftboxes', 'Yayında GiftBox'],
  ['openReports', 'Açık rapor'],
  ['bannedUsers', 'Yasaklı hesap'],
]

export default function Dashboard() {
  const [stats, setStats] = useState(null)
  const [error, setError] = useState('')

  useEffect(() => {
    api('/stats').then(setStats).catch((e) => setError(e.message))
  }, [])

  return (
    <>
      <h2>Genel Bakış</h2>
      {error && <p className="error-note">{error}</p>}
      <div className="stat-grid">
        {CARDS.map(([key, label]) => (
          <div className="stat" key={key}>
            <div className="num">{stats ? stats[key] : '·'}</div>
            <div className="lbl">{label}</div>
          </div>
        ))}
      </div>
    </>
  )
}
