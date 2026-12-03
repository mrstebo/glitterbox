import type { ProfileCardData } from '@/types/profile-card'

// A competition, as the app's pages draw it (see CompetitionsController).
export type Phase = 'upcoming' | 'entries' | 'voting' | 'counting' | 'finished'

export type CompetitionSummary = {
  slug: string
  title: string
  theme: string
  theme_name: string
  emoji: string
  pattern: string
  phase: Phase
  entries_open_at: string
  voting_opens_at: string
  voting_closes_at: string
  entries: number
}

export type Entry = {
  id: number
  card: ProfileCardData
  place: 1 | 2 | 3 | null
  votes: number | null
}

export const MEDALS = { 1: '🏆', 2: '🥈', 3: '🥉' } as const

export const when = (iso: string) =>
  new Date(iso).toLocaleString(undefined, { weekday: 'short', day: 'numeric', month: 'short', hour: 'numeric', minute: '2-digit' })

// What's happening now, in a few words.
export const phaseLine = (c: CompetitionSummary) =>
  ({
    upcoming: `Entries open ${when(c.entries_open_at)}`,
    entries: `Entries open until ${when(c.voting_opens_at)}`,
    voting: `Voting closes ${when(c.voting_closes_at)}`,
    counting: 'Counting the votes…',
    finished: 'Finished',
  })[c.phase]
