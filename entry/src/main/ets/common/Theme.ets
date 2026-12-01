export const BG: string = '#0C0D10';
export const SURFACE: string = '#17191E';
export const SURFACE_2: string = '#20232A';
export const SURFACE_3: string = '#292D36';
export const BORDER: string = '#2B2F38';
export const TEXT: string = '#F4F1E9';
export const MUTED: string = '#8F949E';
export const DIM: string = '#666B75';
export const LIME: string = '#D8F26A';
export const LIME_DARK: string = '#9DB33F';
export const AMBER: string = '#F2B36D';
export const MINT: string = '#7FE0C0';
export const BLUE: string = '#8FB8FF';
export const DANGER: string = '#FF8585';
export const CARD_RADIUS: number = 22;
export const INK: string = '#14160F';

export function greeting(): string {
  const hour = new Date().getHours();
  if (hour < 6) {
    return '夜深了';
  }
  if (hour < 11) {
    return '早上好';
  }
  if (hour < 14) {
    return '中午好';
  }
  if (hour < 18) {
    return '下午好';
  }
  return '晚上好';
}

export function todayLabel(): string {
  const d = new Date();
  const weeks = ['日', '一', '二', '三', '四', '五', '六'];
  return (d.getMonth() + 1) + ' 月 ' + d.getDate() + ' 日 · 周' + weeks[d.getDay()];
}

export function shortNumber(value: number): string {
  if (value >= 10000) {
    return (value / 10000).toFixed(1) + 'w';
  }
  if (value >= 1000) {
    return (value / 1000).toFixed(1) + 'k';
  }
  return value.toString();
}
