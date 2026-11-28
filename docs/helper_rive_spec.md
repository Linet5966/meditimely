# Nuru — Animated Helper Character & Rive Specification

## 1. Character Concept
- **Default Name**: **Nuru** (Swahili for *Light* — user-customizable during onboarding).
- **Form**: A soft, glowing "heart-leaf sun-sprout" orb companion — culturally inclusive, gender-neutral, warm, and encouraging, never childish or clinical.
- **Silhouette**: Rounded pebble/orb body with a gentle sprouting two-leaf crown, expressive curved eyes, soft blush cheeks, and a warm ambient aura ring.

## 2. Color Palette
| Role | Hex | Usage |
| :--- | :--- | :--- |
| Primary Teal | `#0D9488` | Body gradient anchor & aura ring |
| Soft Mint Green | `#34D399` | Leaf sprout & celebrate/calm glow |
| Warm Coral | `#FB7185` | Heart pulse, cheeks & pregnancy aura |
| Cream Highlight | `#FFFDF8` | Eye catchlights & soft rim glow |
| Deep Slate | `#1E293B` | Eyes & expressive smile curves |

## 3. Rive Artboard & State Machine Setup (`assets/animations/helper_nuru.riv`)
- **Target file size**: `< 220 KB` (vector shapes only, no raster images).
- **Artboard Name**: `NuruCompanion` (`400 x 400 px`, transparent background).
- **State Machine Name**: `NuruStateMachine`

### Inputs
| Input Name | Type | Range / Values | Purpose |
| :--- | :--- | :--- | :--- |
| `state` | `Number` | `0` – `9` | Selects active emotional/behavioral animation |
| `isTalking` | `Boolean` | `true` / `false` | Drives gentle mouth/aura pulse during speech |
| `moodIntensity` | `Number` | `0` – `100` | Scales bounce amplitude & glow brightness |

### State Index Mapping
| `state` | Key | Animation Behavior |
| :---: | :--- | :--- |
| `0` | `idle` | 3.2s gentle chest breathing + periodic natural blink |
| `1` | `wave` | Friendly side-leaf wave + warm smile |
| `2` | `celebrate` | Joyful upward bounce + leaf sparkle burst |
| `3` | `concerned` | Soft head tilt + empathetic brow curve (never scolding) |
| `4` | `encourage` | Confident upward nod + coral heart glow |
| `5` | `proud` | Golden-teal halo shimmer + celebratory bounce |
| `6` | `calm` | Slow 4s inhale / 4s exhale expansion ring |
| `7` | `sleep` | Half-closed peaceful eyes + floating `zZz` |
| `8` | `talk` | Rhythmic mouth/orb ripple synced with `isTalking` |
| `9` | `pregnancy` | Soft coral-gold belly/heart glow pulse |

## 4. Runtime Fallback & Reduce Motion
`HelperAvatar` loads `assets/animations/helper_nuru.riv` via `rive` (`0.14+` native runtime). If the `.riv` binary is not yet bundled or system/app **Reduce Motion** is active, `HelperAvatar` seamlessly renders a crisp vector `CustomPainter` representation of Nuru with gentle state-aware expressions and static accessibility support.
