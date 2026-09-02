// Sayfaların ortak küçük parçaları.

// Sunucu 'Active' der ama 24 saati geçmiş bir kutu artık yayında değildir;
// süre bilgisini durumla birleştirip rozete tek kelime veriyoruz.
export function liveStatus(g) {
  if (g.status === 'Active') {
    return new Date(g.expiresAt) > new Date() ? 'Live' : 'Expired'
  }
  return g.status
}

export function fmtDate(value) {
  if (!value) return '—';
  const d = new Date(value);
  return d.toLocaleDateString('tr-TR', {
    day: 'numeric', month: 'short', year: 'numeric',
    hour: '2-digit', minute: '2-digit',
  });
}

export function StatusBadge({ status, isDeleted }) {
  if (isDeleted) return <span className="pill-badge gray">Silinmiş</span>;
  const map = {
    Active: ['active', 'Aktif'],
    Banned: ['banned', 'Yasaklı'],
    Suspended: ['banned', 'Askıda'],
    Restricted: ['gray', 'Kısıtlı'],
    Live: ['active', 'Yayında'],
    Removed: ['banned', 'Kaldırıldı'],
    Expired: ['gray', 'Süresi doldu'],
    Open: ['blue', 'Açık'],
    ActionTaken: ['active', 'İşlem yapıldı'],
    Dismissed: ['gray', 'Yoksayıldı'],
    Hidden: ['gray', 'Gizli'],
  };
  const [cls, label] = map[status] ?? ['gray', status];
  return <span className={'pill-badge ' + cls}>{label}</span>;
}

export function Pager({ page, total, pageSize, onPage }) {
  const pages = Math.max(1, Math.ceil(total / pageSize));
  if (pages <= 1) return null;
  return (
    <div className="pager">
      <span>{total} kayıt · sayfa {page}/{pages}</span>
      <button className="btn quiet small" disabled={page <= 1}
        onClick={() => onPage(page - 1)}>‹ Önceki</button>
      <button className="btn quiet small" disabled={page >= pages}
        onClick={() => onPage(page + 1)}>Sonraki ›</button>
    </div>
  );
}

export function Empty({ children }) {
  return <div className="empty">{children}</div>;
}
