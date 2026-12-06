export type FlashData = {
  notice?: string
  alert?: string
}

export type CurrentUser = {
  email_address: string
  username: string | null
  profile_url: string | null
}

export type Signups = {
  open: boolean
  opens_at: string | null
  opening_day: string | null
}

export type SharedProps = {
  signups: Signups
  current_user: CurrentUser | null
  profile_domain: string
  friend_requests_count: number
  moderation_waiting: number | null
}
