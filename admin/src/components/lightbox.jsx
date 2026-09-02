import { useCallback, useEffect, useState } from 'react'

// Tam ekran görsel: herhangi bir küçük resme show(urls, i) bağlanır,
// sayfanın sonuna <lb.element /> konur. Esc / boşluğa tık kapatır,
// ‹ › ve ok tuşları gezdirir.
export function useLightbox() {
  const [state, setState] = useState(null)

  const show = useCallback((urls, index = 0) => (e) => {
    e.stopPropagation()
    const list = Array.isArray(urls) ? urls : [urls]
    if (list.length === 0) return
    setState({ urls: list, index })
  }, [])

  useEffect(() => {
    if (!state) return undefined
    const key = (e) => {
      if (e.key === 'Escape') setState(null)
      if (e.key === 'ArrowRight') {
        setState((s) => s && { ...s, index: (s.index + 1) % s.urls.length })
      }
      if (e.key === 'ArrowLeft') {
        setState((s) => s && {
          ...s, index: (s.index - 1 + s.urls.length) % s.urls.length,
        })
      }
    }
    window.addEventListener('keydown', key)
    return () => window.removeEventListener('keydown', key)
  }, [state])

  const element = state ? (
    <div className="lightbox" onClick={() => setState(null)}>
      {state.urls.length > 1 && (
        <button className="lb-nav lb-prev" onClick={(e) => {
          e.stopPropagation()
          setState((s) => ({
            ...s, index: (s.index - 1 + s.urls.length) % s.urls.length,
          }))
        }}>‹</button>
      )}
      <img src={state.urls[state.index]} alt=""
        onClick={(e) => e.stopPropagation()} />
      {state.urls.length > 1 && (
        <button className="lb-nav lb-next" onClick={(e) => {
          e.stopPropagation()
          setState((s) => ({ ...s, index: (s.index + 1) % s.urls.length }))
        }}>›</button>
      )}
      <button className="lb-close" onClick={() => setState(null)}>✕</button>
      {state.urls.length > 1 && (
        <div className="lb-count">{state.index + 1} / {state.urls.length}</div>
      )}
    </div>
  ) : null

  return { show, element }
}
