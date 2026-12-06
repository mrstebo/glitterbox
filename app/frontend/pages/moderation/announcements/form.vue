<script setup lang="ts">
import { Head, Link, useForm } from '@inertiajs/vue3'
import AppLayout from '@/layouts/AppLayout.vue'

defineOptions({ layout: AppLayout })

type Fields = { title: string; body: string; starts_at: string; ends_at: string }

const props = defineProps<{
  announcement: Partial<Fields> & { id?: number }
  editing: boolean
}>()

const form = useForm<Fields>({
  title: props.announcement.title ?? '',
  body: props.announcement.body ?? '',
  starts_at: props.announcement.starts_at ?? '',
  ends_at: props.announcement.ends_at ?? '',
})

const submit = () =>
  props.editing ? form.patch(`/moderation/announcements/${props.announcement.id}`) : form.post('/moderation/announcements')
const error = (field: keyof Fields) => form.errors[field] && [form.errors[field]].flat()[0]
</script>

<template>
  <Head :title="editing ? 'Edit announcement' : 'New announcement'" />

  <form class="card form" @submit.prevent="submit">
    <p><Link href="/moderation/announcements">← Announcements</Link></p>
    <h1>{{ editing ? 'Edit announcement' : 'New announcement' }}</h1>

    <label>
      Title
      <input v-model="form.title" required maxlength="120" placeholder="The Grand Opening is on!" />
      <small v-if="error('title')" class="error">{{ error('title') }}</small>
    </label>

    <label>
      What it says
      <textarea v-model="form.body" rows="5" maxlength="5000" />
      <small class="hint">The same formatting as an About me: bold, italics, links and lists.</small>
    </label>

    <div class="competition-form-dates">
      <label>
        Show it from
        <input v-model="form.starts_at" type="datetime-local" required />
      </label>
      <label>
        Until (leave empty to keep it up)
        <input v-model="form.ends_at" type="datetime-local" />
        <small v-if="error('ends_at')" class="error">{{ error('ends_at') }}</small>
      </label>
    </div>

    <div class="actions">
      <button type="submit" class="button" :disabled="form.processing">Save</button>
    </div>
  </form>
</template>
