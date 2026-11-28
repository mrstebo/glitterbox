export type FlashData = {
  notice?: string
  alert?: string
}

export type CurrentUser = {
  email_address: string
  username: string | null
}

export type SharedProps = {
  current_user: CurrentUser | null
}
