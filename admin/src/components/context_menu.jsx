import { useCallback, useEffect, useState } from 'react'

// Sağ tık menüsü: bir satıra onContextMenu={menu.open(items)} bağlanır,
// sayfanın sonuna <menu.element /> konur. Dışarı tıklama ve Esc kapatır.
export function useContextMenu() {
  const [state, setState] = useState(null)

  useEffect(() => {
    if (!state) return undefined
    const close = () => setState(null)
    const key = (e) => { if (e.key === 'Escape') setState(null) }
    window.addEventListener('click', close)
    window.addEventListener('contextmenu', close)
    window.addEventListener('keydown', key)
    window.addEventListener('scroll', close, true)
    return () => {
      window.removeEventListener('click', close)
      window.removeEventListener('contextmenu', close)
      window.removeEventListener('keydown', key)
      window.removeEventListener('scroll', close, true)
    }
  }, [state])

  const open = useCallback((items) => (e) => {
    e.preventDefault()
    e.stopPropagation()
    // Menü ekran kenarından taşmasın.
    const x = Math.min(e.clientX, window.innerWidth - 210)
    const y = Math.min(e.clientY, window.innerHeight - items.length * 38 - 20)
    setState({ x, y, items })
  }, [])

  const element = state ? (
    <div className="ctx-menu" style={{ left: state.x, top: state.y }}
      onContextMenu={(e) => e.preventDefault()}>
      {state.items.map((item, i) =>
        item === '-' ? <hr key={i} /> : (
          <button key={i}
            className={item.danger ? 'danger-item' : ''}
            onClick={() => { setState(null); item.run() }}>
            {item.label}
          </button>
        ))}
    </div>
  ) : null

  return { open, element }
}
