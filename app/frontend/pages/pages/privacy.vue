<script setup lang="ts">
import { Head } from '@inertiajs/vue3'
import AppLayout from '@/layouts/AppLayout.vue'

defineOptions({ layout: AppLayout })
</script>

<template>
  <Head title="Privacy" />

  <article class="card prose">
    <h1>Privacy</h1>
    <p>Glitterbox is a hobby project, built in public on <a href="https://www.mrstebo.co.uk">mrstebo.co.uk</a>. Here's what it keeps about you, and why.</p>

    <h2>The waitlist</h2>
    <p>If you join the waitlist, we keep your email address and the username you'd like, and nothing else. We use them to:</p>
    <ul>
      <li>send you one email to confirm the address is yours,</li>
      <li>hold your username until a week after the doors open,</li>
      <li>and send you one email when the doors open.</li>
    </ul>
    <p>If you don't confirm within a day, we delete the address. When you sign up, or a month after the doors open, we delete it too. Every email has a link to leave the waitlist straight away.</p>

    <h2>Your account</h2>
    <p>Your email address is only for signing in and resetting your password. It's never shown to anyone, moderators included.</p>
    <p>Profile pages don't set cookies. Each profile counts how many times it's been viewed, and to count each visitor once a day we keep a scrambled fingerprint of their IP address for a day. We never store the address itself.</p>
  </article>
</template>
