import { useState } from 'react'
import { api } from '../api.js'

export default function BanModal({ user, onClose, onDone, onError }) {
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
