<script setup lang="ts">
import { Head, Link, router, usePage } from '@inertiajs/vue3'
import { ref } from 'vue'
import AppLayout from '@/layouts/AppLayout.vue'
import ProfileCard from '@/components/ProfileCard.vue'
import type { ProfileCardData } from '@/types/profile-card'

defineOptions({ layout: AppLayout })

defineProps<{
  competition: { slug: string; title: string; emoji: string; phase: 'entries' | 'voting' } | null
  favourites: ProfileCardData[]
  random: ProfileCardData[]
  newest: ProfileCardData[]
  updated: ProfileCardData[]
  friends: ProfileCardData[] | null
}>()

const page = usePage()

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
  const days = Math.floor((Date.now() - new Date(iso).getTime()) / 86_400_000)
  return days < 1 ? 'today' : days === 1 ? 'yesterday' : `${days} days ago`
}
</script>

<template>
  <Head title="Glitterbox" />

  <section class="hero">
    <h1>Make your page <em>yours</em> again ✨</h1>
    <p>
      Backgrounds, colours, a Top 8 and a profile song. All the fun of a 2006 profile,
      without the 2006 security holes.
    </p>
    <Link v-if="page.props.current_user" href="/profile/edit" class="button">Edit your profile</Link>
    <Link v-else href="/registration/new" class="button">Claim your page</Link>
  </section>

  <Link v-if="competition" :href="`/competitions/${competition.slug}`" class="card competition-banner">
    {{ competition.emoji }} <strong>{{ competition.title }}</strong> is on!
    {{ competition.phase === 'entries' ? 'Dress up your profile and enter.' : 'Come and pick your favourite.' }}
  </Link>

  <div class="home-sections">
    <section v-if="friends?.length" class="home-section">
      <h2>Your friends' latest</h2>
      <div class="card-grid">
        <ProfileCard v-for="card in friends" :key="card.username" :card="card" :note="`updated ${ago(card.updated_at)}`" />
      </div>
    </section>

    <section v-if="favourites.length" class="home-section">
      <h2>Glitterbox favourites</h2>
      <p class="hint home-hint">The pages people have upvoted the most lately.</p>
      <div class="card-grid">
        <ProfileCard v-for="card in favourites" :key="card.username" :card="card" />
      </div>
    </section>

    <section id="profiles" class="home-section">
      <header>
        <h2>Have a look around</h2>
        <button type="button" class="button" :disabled="shuffling" @click="shuffle">🔀 Shuffle</button>
      </header>
      <!-- A shuffle swaps the whole dozen, so fade the old set out, then bring the new
           one in, each card a moment after the one before (its --i is its position). -->
      <Transition name="shuffle" mode="out-in">
        <div :key="random.map((card) => card.username).join()" class="card-grid">
          <ProfileCard v-for="(card, index) in random" :key="card.username" :card="card" :style="{ '--i': index }" />
        </div>
      </Transition>
      <p v-if="!random.length" class="hint">Nobody's sharing their profile yet. Yours could be the first!</p>
    </section>

    <section v-if="newest.length" class="home-section">
      <h2>New on Glitterbox</h2>
      <div class="card-grid">
        <ProfileCard v-for="card in newest" :key="card.username" :card="card" :note="`joined ${ago(card.joined_at)}`" />
      </div>
    </section>

    <section v-if="updated.length" class="home-section">
      <h2>Recently updated</h2>
      <div class="card-grid">
        <ProfileCard v-for="card in updated" :key="card.username" :card="card" :note="`updated ${ago(card.updated_at)}`" />
      </div>
    </section>
  </div>
</template>
