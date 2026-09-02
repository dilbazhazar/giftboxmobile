import { useCallback, useEffect, useState } from 'react'
import { api } from '../api.js'
import { Empty, Pager, fmtDate } from '../ui.jsx'

const ACTIONS = {
  'ban': ['banned', 'Yasaklama'],
  'unban': ['active', 'Yasak kaldırma'],
  'giftbox-remove': ['banned', 'GiftBox kaldırma'],
  'report-resolve': ['blue', 'Rapor çözümü'],
  'referral-settings': ['gray', 'Referral ayarı'],
  'announcement': ['blue', 'Duyuru'],
}

export default function Audit() {
  const [page, setPage] = useState(1)
  const [data, setData] = useState(null)
  const [error, setError] = useState('')

  const load = useCallback(() => {
    api('/audit?page=' + page).then(setData).catch((e) => setError(e.message))
  }, [page])

  useEffect(load, [load])

  return (
    <>
      <h2>Denetim Kaydı</h2>
      <p className="muted" style={{ marginTop: -12 }}>
        Panelde yapılan her işlem: kim, ne, neye, ne zaman.
      </p>
      {error && <p className="error-note">{error}</p>}
      <div className="card">
        <table>
          <thead>
            <tr>
              <th>İşlem</th>
              <th>Yapan</th>
              <th>Hedef</th>
              <th>Detay</th>
              <th>Zaman</th>
            </tr>
          </thead>
          <tbody>
            {data?.actions.map((a) => {
              const [cls, label] = ACTIONS[a.action] ?? ['gray', a.action]
              return (
                <tr key={a.id}>
                  <td><span className={'pill-badge ' + cls}>{label}</span></td>
                  <td>{a.adminUsername}</td>
                  <td className="mono muted">{a.targetId ?? '—'}</td>
                  <td style={{ maxWidth: 340 }} className="muted">{a.detail ?? '—'}</td>
                  <td className="muted">{fmtDate(a.createdAt)}</td>
                </tr>
              )
            })}
          </tbody>
        </table>
        {data && data.actions.length === 0 && <Empty>Kayıt yok.</Empty>}
      </div>
      {data && <Pager page={data.page} total={data.total} pageSize={data.pageSize} onPage={setPage} />}
    </>
  )
}
