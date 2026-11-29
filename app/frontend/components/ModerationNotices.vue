<script setup lang="ts">
import { useForm } from '@inertiajs/vue3'
import { ref } from 'vue'

export type Notice = {
  case_id: number
  what: string
  reason: string | null
  appealable: boolean
  appeal: 'waiting' | 'upheld' | 'overturned' | null
}

// Anything moderation has hidden, and why. Never a mystery, always appealable once.
defineProps<{ notices: Notice[] }>()

const appealing = ref<number | null>(null)
const form = useForm({ case_id: 0, note: '' })
const appeal = (caseId: number) => {
  form.case_id = caseId
  form.post('/appeals', { preserveScroll: true, onSuccess: () => (appealing.value = null) })
}
</script>

<template>
  <section v-for="notice in notices" :key="notice.case_id" class="moderation-notice" role="status">
    <template v-if="notice.appeal === 'overturned'">
      <strong>Good news:</strong> a moderator looked again, and {{ notice.what.charAt(0).toLowerCase() + notice.what.slice(1) }} is back. Sorry about that!
    </template>
    <template v-else>
      <strong>{{ notice.what }} {{ notice.what.endsWith('suspended') ? '' : 'is hidden' }}.</strong>
      <span v-if="notice.reason"> {{ notice.reason }}</span>

      <p v-if="notice.appeal === 'waiting'" class="hint">You've asked a person to look again. They'll let you know.</p>
      <p v-else-if="notice.appeal === 'upheld'" class="hint">A moderator looked again and agreed, so it stays hidden.</p>
      <template v-else-if="notice.appealable">
        <button v-if="appealing !== notice.case_id" type="button" class="link-button" @click="appealing = notice.case_id">
          Think we got it wrong? Ask a person to look again
        </button>
        <form v-else class="appeal-form" @submit.prevent="appeal(notice.case_id)">
          <label>
            Tell them why (optional)
            <textarea v-model="form.note" rows="3" maxlength="1000" />
          </label>
          <div class="actions">
            <button type="submit" class="button" :disabled="form.processing">Ask for a review</button>
            <button type="button" class="link-button" @click="appealing = null">Cancel</button>
          </div>
        </form>
      </template>
    </template>
  </section>
</template>
