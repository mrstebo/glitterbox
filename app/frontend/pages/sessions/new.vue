<script setup lang="ts">
import { Head, Link, useForm } from '@inertiajs/vue3'
import AppLayout from '@/layouts/AppLayout.vue'

defineOptions({ layout: AppLayout })

const form = useForm({
  email_address: '',
  password: '',
})

function submit() {
  form.post('/session', { onFinish: () => form.reset('password') })
}
</script>

<template>
  <Head title="Sign in" />

  <form class="card form" @submit.prevent="submit">
    <h1>Sign in</h1>

    <label>
      Email address
      <input v-model="form.email_address" type="email" autocomplete="username" required autofocus />
    </label>

    <label>
      Password
      <input v-model="form.password" type="password" autocomplete="current-password" required />
    </label>

    <button type="submit" class="button" :disabled="form.processing">Sign in</button>

    <p class="form-footer">
      <a href="/passwords/new">Forgotten your password?</a> ·
      <Link href="/registration/new">Create an account</Link>
    </p>
  </form>
</template>
