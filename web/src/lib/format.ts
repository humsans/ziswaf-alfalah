const rupiahFormatter = new Intl.NumberFormat('id-ID', {
  style: 'currency',
  currency: 'IDR',
  maximumFractionDigits: 0,
});

const rupiahDecimalFormatter = new Intl.NumberFormat('id-ID', {
  style: 'currency',
  currency: 'IDR',
  minimumFractionDigits: 0,
  maximumFractionDigits: 2,
});

const numberFormatter = new Intl.NumberFormat('id-ID');

const kgFormatter = new Intl.NumberFormat('id-ID', {
  minimumFractionDigits: 0,
  maximumFractionDigits: 2,
});

const dateTimeFormatter = new Intl.DateTimeFormat('id-ID', {
  day: '2-digit',
  month: 'short',
  year: 'numeric',
  hour: '2-digit',
  minute: '2-digit',
  timeZone: 'Asia/Jakarta',
});

const dateShortFormatter = new Intl.DateTimeFormat('id-ID', {
  day: '2-digit',
  month: 'short',
  year: 'numeric',
});

export function toNumber(val: string | number | null | undefined): number {
  if (typeof val === 'number') return Number.isFinite(val) ? val : 0;
  if (!val) return 0;
  const parsed = Number(val);
  return Number.isFinite(parsed) ? parsed : 0;
}

export function formatRupiah(val: string | number | null | undefined): string {
  const n = toNumber(val);
  if (Math.abs(n % 1) > 0.001) {
    return rupiahDecimalFormatter.format(n);
  }
  return rupiahFormatter.format(n);
}

export function formatCompactRupiah(val: number): string {
  if (val >= 1_000_000_000) return `Rp${(val / 1_000_000_000).toFixed(1)}M`;
  if (val >= 1_000_000) return `Rp${(val / 1_000_000).toFixed(1)}Jt`;
  if (val >= 1_000) return `Rp${(val / 1_000).toFixed(0)}Rb`;
  return `Rp${val}`;
}

export function formatKg(val: string | number | null | undefined): string {
  return `${kgFormatter.format(toNumber(val))} kg`;
}

export function formatNumber(val: number | null | undefined): string {
  return numberFormatter.format(val ?? 0);
}

export function formatDateTime(iso: string): string {
  const date = new Date(iso);
  if (Number.isNaN(date.getTime())) return iso;
  return `${dateTimeFormatter.format(date)} WIB`;
}

export function formatDateLabel(yyyyMmDd: string): string {
  const parts = yyyyMmDd.split('-');
  if (parts.length !== 3) return yyyyMmDd;
  const date = new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]));
  if (Number.isNaN(date.getTime())) return yyyyMmDd;
  return dateShortFormatter.format(date);
}

export function normalizeDecimalInput(raw: string): string {
  const cleaned = raw.trim().replace(',', '.');
  if (!cleaned) return '0';
  const num = Number(cleaned);
  if (!Number.isFinite(num) || num < 0) return '0';
  return cleaned;
}
