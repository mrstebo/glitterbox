<script setup lang="ts">
import { Head, Link, useForm, usePage } from '@inertiajs/vue3'
import { computed } from 'vue'
import AppLayout from '@/layouts/AppLayout.vue'

defineOptions({ layout: AppLayout })

// From the waitlist's "doors are open" email: the username you reserved.
const props = defineProps<{ username?: string }>()

const form = useForm({
  username: props.username ?? '',
  email_address: '',
  password: '',
})

// Shows people where their page will live as they type.
const page = usePage()
const previewUrl = computed(() => `${form.username.trim().toLowerCase() || 'you'}.${page.props.profile_domain}`)

function submit() {
  form.post('/registration', { onFinish: () => form.reset('password') })
}
</script>

<template>
  <Head title="Sign up" />

  <form class="card form" @submit.prevent="submit">
    <h1>Claim your page</h1>

    <label>
      Username
      <input v-model="form.username" autocomplete="nickname" required autofocus />
      <small class="hint">Your page: <code>{{ previewUrl }}</code></small>
      <small v-if="form.errors.username" class="error">{{ form.errors.username[0] }}</small>
    </label>

    <label>
      Email address
      <input v-model="form.email_address" type="email" autocomplete="email" required />
      <small v-if="form.errors.email_address" class="error">{{ form.errors.email_address[0] }}</small>
    </label>

    <label>
      Password
      <input v-model="form.password" type="password" autocomplete="new-password" required minlength="8" />
      <small v-if="form.errors.password" class="error">{{ form.errors.password[0] }}</small>
    </label>

    <button type="submit" class="button" :disabled="form.processing">Sign up</button>

    <p class="form-footer">Already have a page? <Link href="/session/new">Sign in</Link></p>
  </form>
</template>
