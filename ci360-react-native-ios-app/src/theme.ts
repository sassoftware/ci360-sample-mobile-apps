export const Colors = {
  primary: '#0378CD',
  secondary: '#14AAF5',
  background: '#F4F7FA',
  surface: '#FFFFFF',
  border: '#D7DEE8',
  text: '#333333',
  muted: '#666666',
  light: '#999999',
  amber: '#F59E0B',
  amberBg: '#FDF1D9',
  danger: '#DC3545',
  green: '#10B981',
  purple: '#7B61FF',
};

export function forToken(token: string): string {
  switch (token) {
    case 'primary':
      return Colors.primary;
    case 'secondary':
      return Colors.secondary;
    case 'amber':
      return Colors.amber;
    case 'danger':
      return Colors.danger;
    case 'green':
      return Colors.green;
    case 'purple':
      return Colors.purple;
    case 'muted':
      return Colors.muted;
    case 'light':
      return Colors.light;
    default:
      return Colors.primary;
  }
}

// Blends a hex color toward the surface color at the given alpha (0-1), approximating
// Flutter's Color.withValues(alpha:) since RN's View backgroundColor needs a solid hex/rgba.
export function tint(hex: string, alpha: number): string {
  const r = parseInt(hex.slice(1, 3), 16);
  const g = parseInt(hex.slice(3, 5), 16);
  const b = parseInt(hex.slice(5, 7), 16);
  return `rgba(${r}, ${g}, ${b}, ${alpha})`;
}
