<script setup lang="ts">
import { Head, Link } from '@inertiajs/vue3'
import AppLayout from '@/layouts/AppLayout.vue'
import ProfileCard from '@/components/ProfileCard.vue'
import { MEDALS, phaseLine, type CompetitionSummary, type Entry } from '@/types/competition'

defineOptions({ layout: AppLayout })

defineProps<{
  running: CompetitionSummary[]
  upcoming: CompetitionSummary[]
  finished: (CompetitionSummary & { winners: Entry[] })[]
}>()
</script>

<template>
  <Head title="Competitions" />

  <div class="competitions-page">
    <section class="hero">
      <h1>Dress up your profile 🎃🎄💘</h1>
      <p>
        Every so often there's a theme. Give your page a makeover, enter it, and everyone picks their favourite.
        Each theme unlocks a seasonal pattern while it's on.
      </p>
    </section>

    <section class="home-section">
      <h2>On now</h2>
      <Link v-for="c in running" :key="c.slug" :href="`/competitions/${c.slug}`" class="card competition-summary" :data-theme="c.theme">
        <span class="competition-emoji" aria-hidden="true">{{ c.emoji }}</span>
        <span>
          <strong>{{ c.title }}</strong>
          <small>{{ phaseLine(c) }} · {{ c.entries }} {{ c.entries === 1 ? 'entry' : 'entries' }} · unlocks {{ c.pattern }}</small>
        </span>
      </Link>
      <p v-if="!running.length" class="hint">Nothing on right now.</p>
    </section>

    <section v-if="upcoming.length" class="home-section">
      <h2>Coming up</h2>
      <Link v-for="c in upcoming" :key="c.slug" :href="`/competitions/${c.slug}`" class="card competition-summary" :data-theme="c.theme">
        <span class="competition-emoji" aria-hidden="true">{{ c.emoji }}</span>
        <span>
          <strong>{{ c.title }}</strong>
          <small>{{ phaseLine(c) }}</small>
        </span>
      </Link>
    </section>

    <section v-if="finished.length" class="home-section">
      <h2>Hall of fame</h2>
      <div v-for="c in finished" :key="c.slug" class="hall-of-fame">
        <h3><Link :href="`/competitions/${c.slug}`">{{ c.emoji }} {{ c.title }}</Link></h3>
        <div class="card-grid">
          <ProfileCard v-for="entry in c.winners" :key="entry.id" :card="entry.card" :note="`${MEDALS[entry.place!]} ${entry.votes} votes`" />
        </div>
        <p v-if="!c.winners.length" class="hint">Nobody placed.</p>
      </div>
    </section>
  </div>
</template>
