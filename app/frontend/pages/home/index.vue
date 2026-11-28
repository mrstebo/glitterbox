<script setup lang="ts">
import { Head, Link, usePage } from '@inertiajs/vue3'
import AppLayout from '@/layouts/AppLayout.vue'

defineOptions({ layout: AppLayout })

const page = usePage()
</script>

<template>
  <Head title="Glitterbox" />

  <section class="hero">
    <h1>Make your page <em>yours</em> again ✨</h1>
    <p>
      Backgrounds, colours, a Top 8 and a profile song. All the fun of a 2006 profile,
      without the 2006 security holes.
    </p>
    <Link v-if="page.props.current_user" href="/profile/edit" class="button">Edit your profile</Link>
    <Link v-else href="/registration/new" class="button">Claim your page</Link>
  </section>
</template>
