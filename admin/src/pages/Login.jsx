import { useState } from 'react'
import { signIn } from '../api.js'

export default function Login() {
  const [username, setUsername] = useState('')
  const [password, setPassword] = useState('')
  const [error, setError] = useState('')
  const [busy, setBusy] = useState(false)

  async function submit(e) {
    e.preventDefault()
    setBusy(true)
    setError('')
    try {
      await signIn(username.trim(), password)
    } catch (err) {
      setError(err.message)
    } finally {
      setBusy(false)
    }
  }

  return (
    <div className="login-wrap">
      <form className="login-card" onSubmit={submit}>
        <img src="/icon.png" alt="GiftBox" />
        <h1>GiftBox Yönetim</h1>
        <p>Yalnızca yetkili kullanıcılar</p>
        <input className="field" placeholder="Kullanıcı adı"
          autoComplete="username" autoFocus
          value={username} onChange={(e) => setUsername(e.target.value)} />
        <input className="field" type="password" placeholder="Parola"
          autoComplete="current-password"
          value={password} onChange={(e) => setPassword(e.target.value)} />
        <button className="btn full" disabled={busy || !username || !password}>
          {busy ? 'Giriş yapılıyor…' : 'Giriş Yap'}
        </button>
        <div className="error-note">{error}</div>
      </form>
    </div>
  )
}
