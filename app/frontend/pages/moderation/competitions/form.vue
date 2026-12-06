<script setup lang="ts">
import { Head, Link, useForm } from '@inertiajs/vue3'
import AppLayout from '@/layouts/AppLayout.vue'

defineOptions({ layout: AppLayout })

type Fields = {
  title: string
  slug: string
  description: string
  theme: string
  entries_open_at: string
  voting_opens_at: string
  voting_closes_at: string
}

const props = defineProps<{
  competition: Partial<Fields>
  editing: boolean
  themes: Record<string, { name: string; emoji: string; pattern: string; launch: boolean }>
}>()

const form = useForm<Fields>({
  title: props.competition.title ?? '',
  slug: props.competition.slug ?? '',
  description: props.competition.description ?? '',
  theme: props.competition.theme ?? 'halloween',
  entries_open_at: props.competition.entries_open_at ?? '',
  voting_opens_at: props.competition.voting_opens_at ?? '',
  voting_closes_at: props.competition.voting_closes_at ?? '',
})

const submit = () =>
  props.editing ? form.patch(`/moderation/competitions/${props.competition.slug}`) : form.post('/moderation/competitions')
const error = (field: keyof Fields) => form.errors[field] && [form.errors[field]].flat()[0]
</script>

<template>
  <Head :title="editing ? `Edit ${competition.title}` : 'New competition'" />

  <form class="card form competition-form" @submit.prevent="submit">
    <p><Link href="/moderation/competitions">← Competitions</Link></p>
    <h1>{{ editing ? `Edit ${competition.title}` : 'New competition' }}</h1>

    <label>
      Title
      <input v-model="form.title" required maxlength="80" placeholder="Spooky Season 2027" />
      <small v-if="error('title')" class="error">{{ error('title') }}</small>
    </label>

    <label>
      Address
      <span class="slug-field">/competitions/<input v-model="form.slug" placeholder="from the title" /></span>
      <small v-if="error('slug')" class="error">{{ error('slug') }}</small>
    </label>

    <fieldset class="report-form">
      <legend>Theme</legend>
      <label v-for="(theme, key) in themes" :key="key" class="choice">
        <input v-model="form.theme" type="radio" name="theme" :value="key" />
        {{ theme.emoji }} {{ theme.name }} <small class="hint">(unlocks {{ theme.pattern }})</small>
      </label>
      <small v-if="themes[form.theme]?.launch" class="hint">
        🚀 A one-off: everyone who enters becomes a founder, with a badge and the Founder gold pattern for good, and
        the top three get medals.
      </small>
    </fieldset>

    <label>
      What's it about? (shown on the competition page)
      <textarea v-model="form.description" rows="3" maxlength="1000" />
    </label>

    <div class="competition-form-dates">
      <label>
        Entries open
        <input v-model="form.entries_open_at" type="datetime-local" required />
      </label>
      <label>
        Voting opens (entries close)
        <input v-model="form.voting_opens_at" type="datetime-local" required />
        <small v-if="error('voting_opens_at')" class="error">{{ error('voting_opens_at') }}</small>
      </label>
      <label>
        Voting closes
        <input v-model="form.voting_closes_at" type="datetime-local" required />
        <small v-if="error('voting_closes_at')" class="error">{{ error('voting_closes_at') }}</small>
      </label>
    </div>
    <small class="hint">The winners are worked out within five minutes of voting closing.</small>

    <div class="actions">
      <button type="submit" class="button" :disabled="form.processing">{{ editing ? 'Save' : 'Set it up' }}</button>
    </div>
  </form>
</template>
