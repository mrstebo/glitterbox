<script setup lang="ts">
import { useForm } from '@inertiajs/vue3'
import { computed } from 'vue'
import DisplayName from '@/components/DisplayName.vue'
import type { RichName } from '@/types/display-name'

export type Case = {
  id: number
  subject: 'avatar' | 'about_me' | 'display_name' | 'interests' | 'profile' | 'bulletin'
  source: 'classifier' | 'report' | 'block_list'
  opened_at: string
  profile: { username: string; name: RichName; profile_url: string; avatar_url: string | null }
  picture_url: string | null
  text: string | null
  scores: Record<string, number | string>
  reports: { reason: string; note: string | null; at: string }[]
  appeal: { note: string | null; at: string } | null
  history: { action: string; reason: string | null; by: string; at: string; you: boolean }[]
}

const props = defineProps<{ kase: Case; actions: Record<string, string> }>()

const SUBJECTS: Record<Case['subject'], string> = {
  avatar: 'New profile picture',
  about_me: 'About me',
  display_name: 'Display name',
  interests: 'Interests',
  profile: 'Reported profile',
  bulletin: 'Bulletin',
}

// Only the actions that make sense for this kind of case.
const choices = computed(() => {
  const hide = props.kase.subject === 'profile' ? ['hide_avatar', 'hide_about_me', 'hide_display_name', 'hide_interests'] : [`hide_${props.kase.subject}`]
  return ['approve', ...hide, 'suspend', 'dismiss'].filter((action) => action in props.actions)
})

// The scores, highest first, as bars.
const scores = computed(() =>
  Object.entries(props.kase.scores)
    .filter((entry): entry is [string, number] => typeof entry[1] === 'number')
    .sort((a, b) => b[1] - a[1]),
)

const youDecidedBefore = computed(() => props.kase.appeal && props.kase.history.some((entry) => entry.you))

const form = useForm({ decision: '', reason: '' })
const decide = (decision: string) => {
  form.decision = decision
  form.post(`/moderation/cases/${props.kase.id}/decision`, { preserveScroll: true })
}
const when = (iso: string) => new Date(iso).toLocaleString()
</script>

<template>
  <article class="card moderation-case">
    <header>
      <span class="case-subject">{{ SUBJECTS[kase.subject] }}</span>
      <span v-if="kase.appeal" class="badge appeal">Appeal</span>
      <span v-if="kase.reports.length" class="badge">Reported {{ kase.reports.length }}×</span>
      <small class="hint">Since {{ when(kase.opened_at) }}</small>
    </header>

    <a :href="kase.profile.profile_url" class="person case-person">
      <img v-if="kase.profile.avatar_url" :src="kase.profile.avatar_url" alt="" class="avatar" width="40" height="40" />
      <span v-else class="avatar avatar-blank" aria-hidden="true">{{ kase.profile.username.charAt(0).toUpperCase() }}</span>
      <DisplayName :name="kase.profile.name" /> <small>@{{ kase.profile.username }}</small>
    </a>

    <img v-if="kase.picture_url" :src="kase.picture_url" alt="The picture to check" class="case-picture" width="200" height="200" />
    <blockquote v-if="kase.text" class="case-text">{{ kase.text }}</blockquote>

    <dl v-if="scores.length" class="case-scores">
      <template v-for="[label, score] in scores" :key="label">
        <dt>{{ label }}</dt>
        <dd><meter min="0" max="1" low="0.5" high="0.9" optimum="0" :value="score" /> {{ Math.round(score * 100) }}%</dd>
      </template>
    </dl>

    <ul v-if="kase.reports.length" class="case-reports">
      <li v-for="(report, index) in kase.reports" :key="index"><strong>{{ report.reason }}</strong><span v-if="report.note">: “{{ report.note }}”</span></li>
    </ul>

    <div v-if="kase.appeal" class="case-appeal">
      <strong>The owner says:</strong> {{ kase.appeal.note ?? '(no note)' }}
      <p v-if="youDecidedBefore" class="error">You made the decision being appealed. If you can, let another moderator take this one.</p>
    </div>

    <ol v-if="kase.history.length" class="case-history">
      <li v-for="(entry, index) in kase.history" :key="index">{{ when(entry.at) }}: {{ entry.action }} (by {{ entry.by }}){{ entry.reason ? `: ${entry.reason}` : '' }}</li>
    </ol>

    <div class="form case-decision">
      <label>
        Why? (the owner sees this)
        <textarea v-model="form.reason" rows="2" maxlength="500" />
      </label>
    </div>
    <div class="case-actions">
      <button v-for="action in choices" :key="action" type="button" :class="action === 'approve' ? 'button' : 'link-button'" :disabled="form.processing" @click="decide(action)">
        {{ actions[action] }}
      </button>
    </div>
  </article>
</template>
