import type { RichName } from '@/types/display-name'

// A profile, as the home page draws it (see app/models/profile_card.rb).
export type ProfileCardData = {
  username: string
  name: RichName
  profile_url: string
  avatar_url: string | null
  mood: { name: string; emoji: string } | null
  playing: boolean
  theme: { accent: string; text: string; background: string; font: string; pattern: string }
  // 🚀 for a founder (they entered Glitterbox's launch competition), or a medal
  // for its top three. Absent on competition entries' cards.
  founder?: string | null
  upvotes: number
  // Whether you've upvoted it: null when you're signed out, or it's your own.
  voted: boolean | null
  joined_at: string
  updated_at: string
}
