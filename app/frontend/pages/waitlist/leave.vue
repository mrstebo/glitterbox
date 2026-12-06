<script setup lang="ts">
import { Head, router } from '@inertiajs/vue3'
import AppLayout from '@/layouts/AppLayout.vue'

defineOptions({ layout: AppLayout })

const props = defineProps<{ token: string; username: string | null }>()

const leave = () => router.post(`/waitlist/leave/${props.token}`)
</script>

<template>
  <Head title="Leave the waitlist" />

  <div class="card form">
    <h1>Leave the waitlist?</h1>
    <template v-if="username">
      <p>We'll delete your email address, and stop holding <strong>@{{ username }}</strong> for you.</p>
      <div class="actions"><button type="button" class="button" @click="leave">Leave the waitlist</button></div>
    </template>
    <p v-else>You're not on the waitlist any more. There's nothing to do!</p>
  </div>
</template>
