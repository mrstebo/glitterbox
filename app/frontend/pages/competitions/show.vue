<script setup lang="ts">
import { Head, Link, router, usePage } from '@inertiajs/vue3'
import { computed, ref } from 'vue'
import AppLayout from '@/layouts/AppLayout.vue'
import ProfileCard from '@/components/ProfileCard.vue'
import { MEDALS, phaseLine, when, type CompetitionSummary, type Entry } from '@/types/competition'

defineOptions({ layout: AppLayout })

const props = defineProps<{
  competition: CompetitionSummary & { description: string; palettes: [string, string, string][] }
  entries: Entry[]
  moderator: boolean
  me: { entry: Entry | null; pick: number | null } | null
}>()

const page = usePage()
const c = computed(() => props.competition)
const processing = ref(false)
const options = { preserveScroll: true, onStart: () => (processing.value = true), onFinish: () => (processing.value = false) }
const enter = () => router.post(`/competitions/${c.value.slug}/enter`, {}, options)
const withdraw = () => confirm('Withdraw your entry?') && router.delete(`/competitions/${c.value.slug}/withdraw`, options)

const note = (entry: Entry) => {
  if (entry.place) return `${MEDALS[entry.place]} ${entry.votes} votes`
  if (c.value.phase === 'finished') return `${entry.votes ?? 0} votes`
  if (props.me?.pick === entry.id) return '✅ your pick'
  return props.me?.entry?.id === entry.id ? 'your entry' : undefined
}

// Moderators can take an entry out, with a reason the entrant will see.
const disqualify = (entry: Entry) => {
  const reason = prompt(`Why is @${entry.card.username}'s entry disqualified?`)
  if (reason) router.post(`/moderation/competitions/${c.value.slug}/entries/${entry.id}/disqualify`, { reason }, options)
}
</script>

<template>
  <Head :title="c.title" />

  <div class="competitions-page">
    <section class="hero competition-hero" :data-theme="c.theme">
      <p class="competition-phase">{{ phaseLine(c) }}</p>
      <h1>{{ c.emoji }} {{ c.title }}</h1>
      <p v-if="c.description">{{ c.description }}</p>
      <dl class="competition-dates">
        <dt>Entries</dt>
        <dd>{{ when(c.entries_open_at) }} to {{ when(c.voting_opens_at) }}</dd>
        <dt>Voting</dt>
        <dd>{{ when(c.voting_opens_at) }} to {{ when(c.voting_closes_at) }}</dd>
        <dt>Unlocks</dt>
        <dd>the <strong>{{ c.pattern }}</strong> pattern, and these colours, in the <Link href="/profile/edit">editor</Link></dd>
      </dl>
      <span class="palettes" aria-hidden="true">
        <span v-for="palette in c.palettes" :key="palette.join()" class="palette">
          <span v-for="colour in palette" :key="colour" class="palette-colour" :style="{ background: colour }" />
        </span>
      </span>
    </section>

    <section class="card competition-you">
      <template v-if="!page.props.current_user">
        <p><Link href="/session/new">Sign in</Link> to enter or vote.</p>
      </template>
      <template v-else-if="c.phase === 'entries'">
        <template v-if="me?.entry">
          <p>
            You're in! Your entry is a snapshot of your profile from when you entered: you can keep changing your profile,
            and enter again to update it, until voting opens.
          </p>
          <div class="actions">
            <a :href="me.entry.card.profile_url" class="button">See your entry</a>
            <button type="button" class="button" :disabled="processing" @click="enter">Enter again with my profile now</button>
            <button type="button" class="link-button" :disabled="processing" @click="withdraw">Withdraw</button>
          </div>
        </template>
        <template v-else>
          <p>Dress your profile up, then enter it. Voters will see it exactly as it looks when you press the button.</p>
          <div class="actions">
            <Link href="/profile/edit" class="button">Dress up my profile</Link>
            <button type="button" class="button" :disabled="processing" @click="enter">Enter my profile</button>
          </div>
        </template>
      </template>
      <p v-else-if="c.phase === 'voting'">
        Pick your favourite: open an entry and press <strong>Vote for this entry</strong>. You get one pick, and you can
        change it until voting closes.
      </p>
      <p v-else-if="c.phase === 'upcoming'">Entries open {{ when(c.entries_open_at) }}. Start planning your look!</p>
      <p v-else-if="c.phase === 'counting'">Voting has closed. The results will be here in a few minutes.</p>
      <p v-else>And the winners are… 🥁</p>
    </section>

    <section class="home-section">
      <h2>Entries <small class="hint">({{ entries.length }})</small></h2>
      <p v-if="c.phase === 'voting'" class="hint home-hint">In a different order for everyone, so nobody's helped by being first.</p>
      <div class="card-grid">
        <div v-for="entry in entries" :key="entry.id" class="entry">
          <ProfileCard :card="entry.card" :note="note(entry)" :class="{ placed: entry.place }" />
          <span class="entry-actions">
            <Link v-if="c.phase === 'voting' && me && me.entry?.id !== entry.id && me.pick !== entry.id" :href="`/competition_votes/new?entry=${entry.id}`">
              🗳️ Vote
            </Link>
            <button v-if="moderator" type="button" class="link-button" @click="disqualify(entry)">Disqualify</button>
          </span>
        </div>
      </div>
      <p v-if="!entries.length" class="hint">No entries yet. Yours could be the first!</p>
    </section>
  </div>
</template>
