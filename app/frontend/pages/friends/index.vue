<script setup lang="ts">
import { Head, Link, router } from '@inertiajs/vue3'
import { onWatcherCleanup, ref, watch } from 'vue'
import AppLayout from '@/layouts/AppLayout.vue'

defineOptions({ layout: AppLayout })

type Person = { username: string; display_name: string; profile_url: string; avatar_url: string | null }
type FriendRequest = Person & { id: number }
type SearchResult = Person & { status: 'friend' | 'requested' | 'asked_you' | 'none' }

defineProps<{
  incoming: FriendRequest[]
  outgoing: FriendRequest[]
  friends: Person[]
  search_results?: SearchResult[]
}>()

const query = ref('')

// Searching asks the server for just the search_results prop (an Inertia
// "partial reload"). Everything else on the page stays as it is.
watch(query, (q) => {
  const timer = setTimeout(() => {
    router.reload({ only: ['search_results'], data: { q }, preserveUrl: true })
  }, 250)
  onWatcherCleanup(() => clearTimeout(timer))
})

const STATUS: Record<SearchResult['status'], string> = {
  friend: 'Already friends',
  requested: 'Request sent',
  asked_you: 'Asked you (see above)',
  none: '',
}
</script>

<template>
  <Head title="Friends" />

  <div class="friends-page">
    <h1>Friends</h1>

    <section v-if="incoming.length" class="card">
      <h2>Friend requests</h2>
      <ul class="people">
        <li v-for="person in incoming" :key="person.id">
          <img v-if="person.avatar_url" :src="person.avatar_url" alt="" class="avatar" width="40" height="40" />
          <span v-else class="avatar avatar-blank" aria-hidden="true">{{ person.username.charAt(0).toUpperCase() }}</span>
          <a :href="person.profile_url" class="person">{{ person.display_name }} <small>@{{ person.username }}</small></a>
          <Link :href="`/friend_requests/${person.id}/accept`" method="post" as="button" class="button">Accept</Link>
          <Link :href="`/friend_requests/${person.id}/decline`" method="post" as="button" class="link-button">Decline</Link>
        </li>
      </ul>
    </section>

    <section class="card">
      <h2>Find people</h2>
      <label class="search">
        <span class="visually-hidden">Search by username</span>
        <input v-model="query" type="search" placeholder="Search by username" autocomplete="off" />
      </label>
      <ul v-if="search_results?.length" class="people">
        <li v-for="person in search_results" :key="person.username">
          <img v-if="person.avatar_url" :src="person.avatar_url" alt="" class="avatar" width="40" height="40" />
          <span v-else class="avatar avatar-blank" aria-hidden="true">{{ person.username.charAt(0).toUpperCase() }}</span>
          <a :href="person.profile_url" class="person">{{ person.display_name }} <small>@{{ person.username }}</small></a>
          <Link
            v-if="person.status === 'none'"
            href="/friend_requests"
            method="post"
            :data="{ username: person.username }"
            as="button"
            class="button"
          >
            Add friend
          </Link>
          <span v-else class="hint">{{ STATUS[person.status] }}</span>
        </li>
      </ul>
      <p v-else-if="query.trim().length >= 2 && search_results" class="hint">Nobody by that name yet.</p>
    </section>

    <section class="card">
      <h2>Your friends ({{ friends.length }})</h2>
      <ul class="people">
        <li v-for="person in friends" :key="person.username">
          <img v-if="person.avatar_url" :src="person.avatar_url" alt="" class="avatar" width="40" height="40" />
          <span v-else class="avatar avatar-blank" aria-hidden="true">{{ person.username.charAt(0).toUpperCase() }}</span>
          <a :href="person.profile_url" class="person">{{ person.display_name }} <small>@{{ person.username }}</small></a>
          <Link :href="`/friends/${person.username}`" method="delete" as="button" class="link-button">Remove</Link>
        </li>
      </ul>
    </section>

    <section v-if="outgoing.length" class="card">
      <h2>Waiting for an answer</h2>
      <ul class="people">
        <li v-for="person in outgoing" :key="person.id">
          <img v-if="person.avatar_url" :src="person.avatar_url" alt="" class="avatar" width="40" height="40" />
          <span v-else class="avatar avatar-blank" aria-hidden="true">{{ person.username.charAt(0).toUpperCase() }}</span>
          <a :href="person.profile_url" class="person">{{ person.display_name }} <small>@{{ person.username }}</small></a>
          <Link :href="`/friend_requests/${person.id}`" method="delete" as="button" class="link-button">Cancel</Link>
        </li>
      </ul>
    </section>
  </div>
</template>
