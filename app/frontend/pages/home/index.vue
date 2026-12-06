<script setup lang="ts">
import { Head, Link, router, useForm, usePage } from '@inertiajs/vue3'
import { computed, ref } from 'vue'
import AppLayout from '@/layouts/AppLayout.vue'
import CountdownClock from '@/components/CountdownClock.vue'
import DisplayName from '@/components/DisplayName.vue'
import PortalBox from '@/components/PortalBox.vue'
import ProfileCard from '@/components/ProfileCard.vue'
import type { RichName } from '@/types/display-name'
import type { ProfileCardData } from '@/types/profile-card'

defineOptions({ layout: AppLayout })

type Author = { username: string; name: RichName; profile_url: string; avatar_url: string | null }

defineProps<{
  competition: { slug: string; title: string; emoji: string; phase: 'entries' | 'voting' } | null
  favourites: ProfileCardData[]
  random: ProfileCardData[]
  newest: ProfileCardData[]
  updated: ProfileCardData[]
  friends: ProfileCardData[] | null
  announcements: { id: number; title: string; body_html: string; starts_at: string }[]
  featured: (ProfileCardData & { about: string | null }) | null
  me: {
    username: string
    name: RichName
    avatar_url: string | null
    profile_url: string
    views: number
    friends: number
    friend_requests: number
    notices: number
    founder: boolean
  } | null
  bulletins: { id: number; body: string; at: string; mine: boolean; state: string; author: Author }[] | null
}>()

const page = usePage()
const signups = computed(() => page.props.signups)

// Shuffling asks the server for a new random dozen, and nothing else (an
// Inertia partial reload). The rest of the page stays exactly as it is.
const shuffling = ref(false)
const shuffle = () =>
  router.reload({
    only: ['random'],
    onStart: () => (shuffling.value = true),
    onFinish: () => (shuffling.value = false),
  })

const ago = (iso: string) => {
  const minutes = Math.floor((Date.now() - new Date(iso).getTime()) / 60_000)
  if (minutes < 60) return minutes < 1 ? 'just now' : `${minutes} min ago`
  const days = Math.floor(minutes / 1440)
  return days < 1 ? `${Math.floor(minutes / 60)} hours ago` : days === 1 ? 'yesterday' : `${days} days ago`
}

// Joining the waitlist. "website" is a honeypot: hidden from people, but
// form-filling bots fill it in, and the server quietly ignores them.
const waitlist = useForm({ email: '', username: '', consent: false, website: '' })
const joinWaitlist = () =>
  waitlist
    .transform((data) => ({ ...data, consent: data.consent ? '1' : '0' }))
    .post('/waitlist', { preserveScroll: true, onSuccess: () => waitlist.reset() })
const waitlistError = (field: 'email' | 'username' | 'consent') => waitlist.errors[field] && [waitlist.errors[field]].flat()[0]

// Signing in from the box on the home page, like the old days.
const signIn = useForm({ email_address: '', password: '' })
const submitSignIn = () => signIn.post('/session', { onFinish: () => signIn.reset('password') })

const bulletin = useForm({ body: '' })
const postBulletin = () => bulletin.post('/bulletins', { preserveScroll: true, onSuccess: () => bulletin.reset() })
const deleteBulletin = (id: number) => router.delete(`/bulletins/${id}`, { preserveScroll: true })
const reportBulletin = (id: number) => {
  if (confirm('Report this bulletin to the moderators?')) router.post(`/bulletins/${id}/report`, {}, { preserveScroll: true })
}
const bulletinError = computed(() => [(bulletin.errors as Record<string, string | string[]>).bulletin].flat()[0])
</script>

<template>
  <Head title="Glitterbox" />

  <div class="portal">
    <!-- Left: you, or how to get in. -->
    <aside class="portal-column portal-left">
      <template v-if="me">
        <PortalBox :title="`Hello, ${me.username}!`" tone="cyan">
          <div class="hello">
            <img v-if="me.avatar_url" :src="me.avatar_url" alt="" class="hello-avatar" width="96" height="96" />
            <span v-else class="hello-avatar card-initial" aria-hidden="true">{{ me.username.charAt(0).toUpperCase() }}</span>
            <div>
              <p class="hello-name"><DisplayName :name="me.name" /></p>
              <p v-if="me.founder" class="hint">🚀 Founder</p>
              <p class="hello-url"><a :href="me.profile_url">{{ me.profile_url.replace(/^https?:\/\//, '').replace(/\/$/, '') }}</a></p>
            </div>
          </div>
          <p class="hello-views">
            Your profile has been viewed <strong>{{ me.views.toLocaleString('en-GB') }}</strong> {{ me.views === 1 ? 'time' : 'times' }}.
          </p>
          <ul class="hello-links">
            <li v-if="me.friend_requests">
              <Link href="/friends" class="hello-alert">🔔 {{ me.friend_requests }} new friend {{ me.friend_requests === 1 ? 'request' : 'requests' }}!</Link>
            </li>
            <li v-if="me.notices"><Link href="/profile/edit" class="hello-alert">⚠️ A moderator has hidden something</Link></li>
            <li><Link href="/profile/edit">✏️ Edit your profile</Link></li>
            <li><Link href="/friends">👯 Your friends ({{ me.friends }})</Link></li>
            <li><Link href="/competitions">🏆 Competitions</Link></li>
          </ul>
        </PortalBox>

        <PortalBox title="Post a bulletin" tone="purple">
          <form class="portal-form" @submit.prevent="postBulletin">
            <label class="visually-hidden" for="bulletin-body">Your bulletin</label>
            <textarea id="bulletin-body" v-model="bulletin.body" rows="3" maxlength="1000" placeholder="Tell all your friends something…" required />
            <small v-if="bulletinError" class="error">{{ bulletinError }}</small>
            <button type="submit" class="button" :disabled="bulletin.processing || !bulletin.body.trim()">📢 Post it</button>
          </form>
        </PortalBox>
      </template>

      <template v-else>
        <PortalBox v-if="!signups.open" id="waitlist" title="Join the waitlist" tone="cyan">
          <p>Glitterbox opens on <strong>{{ signups.opening_day }}</strong>. Get on the list, and hold your username until then.</p>
          <form class="portal-form" @submit.prevent="joinWaitlist">
            <label>
              Username
              <input v-model="waitlist.username" autocomplete="nickname" required maxlength="30" />
              <small class="hint">Your page: <code>{{ waitlist.username.trim().toLowerCase() || 'you' }}.{{ page.props.profile_domain }}</code></small>
              <small v-if="waitlistError('username')" class="error">{{ waitlistError('username') }}</small>
            </label>
            <label>
              Email address
              <input v-model="waitlist.email" type="email" autocomplete="email" required />
              <small v-if="waitlistError('email')" class="error">{{ waitlistError('email') }}</small>
            </label>
            <!-- People never see this one. -->
            <label class="honeypot" aria-hidden="true">
              Website
              <input v-model="waitlist.website" name="website" tabindex="-1" autocomplete="off" />
            </label>
            <label class="choice">
              <input v-model="waitlist.consent" type="checkbox" name="consent" />
              <small>Email me to confirm, and once when the doors open. Nothing else. (<Link href="/privacy">Privacy</Link>)</small>
            </label>
            <small v-if="waitlistError('consent')" class="error">{{ waitlistError('consent') }}</small>
            <button type="submit" class="button" :disabled="waitlist.processing">⏳ Hold my name</button>
          </form>
        </PortalBox>
        <PortalBox v-else title="Join Glitterbox" tone="cyan">
          <p>Make a page that's all yours: colours, backgrounds, a Top 8 and a profile song.</p>
          <Link href="/registration/new" class="button big-button">Sign up! It's free</Link>
        </PortalBox>

        <PortalBox title="Member sign in" tone="purple">
          <form class="portal-form" @submit.prevent="submitSignIn">
            <label>Email <input v-model="signIn.email_address" type="email" autocomplete="username" required /></label>
            <label>Password <input v-model="signIn.password" type="password" autocomplete="current-password" required /></label>
            <button type="submit" class="button" :disabled="signIn.processing">Sign in</button>
            <Link href="/passwords/new" class="hint">Forgotten your password?</Link>
          </form>
        </PortalBox>
      </template>

      <PortalBox v-if="announcements.length" title="Glitterbox news" tone="gold">
        <article v-for="a in announcements" :key="a.id" class="announcement">
          <h3>{{ a.title }}</h3>
          <!-- Cleaned on the server by AboutMeSanitizer, like an About me. -->
          <div class="announcement-body" v-html="a.body_html" />
        </article>
      </PortalBox>
    </aside>

    <!-- Middle: what's happening. -->
    <div class="portal-column portal-main">
      <PortalBox v-if="!signups.open && !me" title="The doors open soon" tone="magenta">
        <div class="pitch">
          <h1>Make your page <em>yours</em> again ✨</h1>
          <p>
            Backgrounds, colours, a Top 8 and a profile song. All the fun of a 2006 profile,
            without the 2006 security holes. Glitterbox opens on <strong>{{ signups.opening_day }}</strong>.
          </p>
          <CountdownClock v-if="signups.opens_at" :to="signups.opens_at" />
          <a href="#waitlist" class="button big-button">⏳ Hold my username</a>
        </div>
      </PortalBox>

      <PortalBox v-if="bulletins" title="Bulletins from your friends" tone="purple">
        <ul v-if="bulletins.length" class="bulletins">
          <li v-for="b in bulletins" :key="b.id" class="bulletin">
            <a :href="b.author.profile_url" class="bulletin-author">
              <img v-if="b.author.avatar_url" :src="b.author.avatar_url" alt="" width="40" height="40" />
              <DisplayName :name="b.author.name" />
            </a>
            <p class="bulletin-body">{{ b.body }}</p>
            <p class="bulletin-meta">
              {{ ago(b.at) }}
              <template v-if="b.mine">
                <span v-if="b.state === 'checking'"> · being checked</span>
                <span v-else-if="b.state === 'hidden'"> · hidden by moderation</span>
                · <button type="button" class="link-button" @click="deleteBulletin(b.id)">Delete</button>
              </template>
              <template v-else>
                · <button type="button" class="link-button" @click="reportBulletin(b.id)">Report</button>
              </template>
            </p>
          </li>
        </ul>
        <p v-else class="hint">No bulletins yet. When your friends post one, it'll show up here.</p>
      </PortalBox>

      <PortalBox v-if="friends?.length" title="Your friends' latest" tone="cyan">
        <div class="card-grid">
          <ProfileCard v-for="card in friends" :key="card.username" :card="card" :note="`updated ${ago(card.updated_at)}`" />
        </div>
      </PortalBox>

      <PortalBox v-if="newest.length" title="Cool new people" tone="magenta">
        <div class="card-grid">
          <ProfileCard v-for="card in newest" :key="card.username" :card="card" :note="`joined ${ago(card.joined_at)}`" />
        </div>
      </PortalBox>

      <PortalBox id="profiles" title="Have a look around" tone="cyan">
        <template #actions>
          <button type="button" class="button small-button" :disabled="shuffling" @click="shuffle">🔀 Shuffle</button>
        </template>
        <!-- A shuffle swaps the whole dozen, so fade the old set out, then bring the new
             one in, each card a moment after the one before (its --i is its position). -->
        <Transition name="shuffle" mode="out-in">
          <div :key="random.map((card) => card.username).join()" class="card-grid">
            <ProfileCard v-for="(card, index) in random" :key="card.username" :card="card" :style="{ '--i': index }" />
          </div>
        </Transition>
        <p v-if="!random.length" class="hint">Nobody's sharing their profile yet. Yours could be the first!</p>
      </PortalBox>

      <PortalBox v-if="updated.length" title="Recently updated" tone="purple">
        <div class="card-grid">
          <ProfileCard v-for="card in updated" :key="card.username" :card="card" :note="`updated ${ago(card.updated_at)}`" />
        </div>
      </PortalBox>
    </div>

    <!-- Right: the spotlight. -->
    <aside class="portal-column portal-right">
      <PortalBox v-if="featured" title="In the spotlight" tone="gold">
        <ProfileCard :card="featured" />
        <p v-if="featured.about" class="spotlight-about">“{{ featured.about }}”</p>
      </PortalBox>

      <PortalBox v-if="competition" title="Competition time!" tone="magenta">
        <p>
          <span class="competition-emoji" aria-hidden="true">{{ competition.emoji }}</span>
          <strong>{{ competition.title }}</strong> is on.
          {{ competition.phase === 'entries' ? 'Dress up your profile and enter!' : 'Come and pick your favourite!' }}
        </p>
        <Link :href="`/competitions/${competition.slug}`" class="button small-button">Take a look</Link>
      </PortalBox>

      <PortalBox v-if="favourites.length" title="Glitterbox favourites" tone="cyan">
        <p class="hint">The pages people have upvoted the most lately.</p>
        <ol class="favourites-list">
          <li v-for="card in favourites" :key="card.username">
            <a :href="card.profile_url"><DisplayName :name="card.name" /></a>
            <small>👍 {{ card.upvotes }}</small>
          </li>
        </ol>
      </PortalBox>

      <PortalBox title="How it's built" tone="purple">
        <p>Glitterbox is built in public, one post at a time.</p>
        <a href="https://www.mrstebo.co.uk/series/building-glitterbox/">Read Building Glitterbox →</a>
      </PortalBox>
    </aside>
  </div>
</template>
