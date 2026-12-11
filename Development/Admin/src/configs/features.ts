/**
 * Screens that are built but switched off. A switched-off screen has no
 * sidebar entry, no command-palette entry, and its address goes to the
 * dashboard. Turn one back on by setting it to true.
 */
export const FEATURES = {
  /** Loyalty points arrive with the Mingler app; hidden until then. */
  loyalty: false,
} as const
