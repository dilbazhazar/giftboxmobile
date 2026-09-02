import { useEffect, useState } from 'react'
import { api } from '../api.js'
import { fmtDate } from '../ui.jsx'

export default function Settings() {
  const [form, setForm] = useState(null)
  const [updatedAt, setUpdatedAt] = useState(null)
  const [saved, setSaved] = useState(false)
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState('')

  useEffect(() => {
    api('/referrals/settings')
      .then((s) => {
        setForm({
          referrerReward: s.referrerReward,
          inviteeReward: s.inviteeReward,
          maxUses: s.maxUses,
        })
        setUpdatedAt(s.updatedAt)
      })
      .catch((e) => setError(e.message))
  }, [])

  function set(key) {
    return (e) => {
      setSaved(false)
      setForm((f) => ({ ...f, [key]: e.target.value }))
    }
  }

  async function save() {
    setBusy(true)
    setError('')
    setSaved(false)
    try {
      const s = await api('/referrals/settings', {
        method: 'PUT',
        body: JSON.stringify({
          referrerReward: Number(form.referrerReward),
          inviteeReward: Number(form.inviteeReward),
          maxUses: Number(form.maxUses),
        }),
      })
      setForm({
        referrerReward: s.referrerReward,
        inviteeReward: s.inviteeReward,
        maxUses: s.maxUses,
      })
      setUpdatedAt(s.updatedAt)
      setSaved(true)
    } catch (e) {
      setError(e.message)
    } finally {
      setBusy(false)
    }
  }

  return (
    <>
      <h2>Ayarlar</h2>
      {error && <p className="error-note">{error}</p>}
      {!form ? <p className="muted">Yükleniyor…</p> : (
        <div className="card pad" style={{ maxWidth: 640 }}>
          <h4>Arkadaşını Getir kampanyası</h4>
          <p className="muted" style={{ marginTop: 0 }}>
            Kaydedilen değerler uygulamada anında geçerli olur — sıradaki
            kayıttan itibaren yeni miktarlar ödenir.
          </p>
          <div className="settings-row">
            <div>
              <label>Davet eden kazanır (GiftCoin)</label>
              <input type="number" min="0" max="100000"
                value={form.referrerReward} onChange={set('referrerReward')} />
            </div>
            <div>
              <label>Davet edilen kazanır (GiftCoin)</label>
              <input type="number" min="0" max="100000"
                value={form.inviteeReward} onChange={set('inviteeReward')} />
            </div>
            <div>
              <label>Kişi başı kullanım limiti</label>
              <input type="number" min="0" max="100"
                value={form.maxUses} onChange={set('maxUses')} />
            </div>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
            <button className="btn" disabled={busy} onClick={save}>
              {busy ? 'Kaydediliyor…' : 'Kaydet'}
            </button>
            {saved && <span className="pill-badge active">Kaydedildi — uygulamada anında geçerli</span>}
          </div>
          {updatedAt && (
            <p className="muted" style={{ marginBottom: 0 }}>
              Son değişiklik: {fmtDate(updatedAt)}
            </p>
          )}
        </div>
      )}
    </>
  )
}
