<script setup lang="ts">
import { computed } from 'vue'
import DisplayName from '@/components/DisplayName.vue'
import type { RichName } from '@/types/display-name'

type Friend = { username: string; display_name: string; name: RichName }

// The Top 8, as an ordered list of usernames. Always replaced, never changed in place.
const chosen = defineModel<string[]>({ required: true })
const props = defineProps<{ friends: Friend[] }>()

const LIMIT = 8
const byUsername = computed(() => Object.fromEntries(props.friends.map((friend) => [friend.username, friend])))
const available = computed(() => props.friends.filter((friend) => !chosen.value.includes(friend.username)))

function move(index: number, by: number) {
  const list = [...chosen.value]
  const to = index + by
  if (to < 0 || to >= list.length) return
  ;[list[index], list[to]] = [list[to], list[index]]
  chosen.value = list
}

function add(username: string) {
  if (chosen.value.length < LIMIT) chosen.value = [...chosen.value, username]
}

function remove(username: string) {
  chosen.value = chosen.value.filter((name) => name !== username)
}
</script>

<template>
  <div class="top-friends-picker">
    <TransitionGroup tag="ol" name="widget" class="widget-list">
      <li v-for="(username, index) in chosen" :key="username">
        <span class="widget-name">
          {{ index + 1 }}.
          <DisplayName v-if="byUsername[username]" :name="byUsername[username].name" />
          <template v-else>{{ username }}</template>
        </span>
        <button type="button" :aria-label="`Move ${username} up`" @click="move(index, -1)">↑</button>
        <button type="button" :aria-label="`Move ${username} down`" @click="move(index, 1)">↓</button>
        <button type="button" @click="remove(username)">Remove</button>
      </li>
    </TransitionGroup>
    <p v-if="!chosen.length" class="hint">Nobody yet. Pick up to {{ LIMIT }} friends below.</p>

    <template v-if="available.length">
      <span class="field-label">Your other friends</span>
      <ul class="widget-list">
        <li v-for="friend in available" :key="friend.username">
          <span class="widget-name"><DisplayName :name="friend.name" /> <small>@{{ friend.username }}</small></span>
          <button type="button" :disabled="chosen.length >= LIMIT" @click="add(friend.username)">Add to Top 8</button>
        </li>
      </ul>
    </template>
  </div>
</template>
