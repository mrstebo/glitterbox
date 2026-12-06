<script setup lang="ts">
import { Link, usePage } from '@inertiajs/vue3'
import { computed } from 'vue'

const page = usePage()
const user = computed(() => page.props.current_user)
const signups = computed(() => page.props.signups)
</script>

<template>
  <!-- A 2006-style header: the logo and a strapline in a big bar, then a row of links. -->
  <header class="site-header">
    <div class="site-header-top">
      <Link href="/" class="logo">Glitter<span>box</span></Link>
      <p class="strapline">Make your page <em>yours</em> again ✨</p>
      <div class="site-header-account">
        <template v-if="user">
          <span class="hint">Hi, <strong>@{{ user.username }}</strong>!</span>
          <Link href="/session" method="delete" as="button" class="link-button">Sign out</Link>
        </template>
        <template v-else>
          <Link href="/session/new">Sign in</Link>
          <Link v-if="signups.open" href="/registration/new" class="button">Sign up</Link>
          <Link v-else href="/#waitlist" class="button">Opens {{ signups.opening_day }}</Link>
        </template>
      </div>
    </div>

    <nav class="site-nav" aria-label="Glitterbox">
      <Link href="/">Home</Link>
      <Link href="/#profiles">Browse</Link>
      <Link href="/competitions">Competitions</Link>
      <template v-if="user">
        <Link href="/friends">
          Friends<span v-if="page.props.friend_requests_count" class="badge">{{ page.props.friend_requests_count }}</span>
        </Link>
        <Link href="/profile/edit">Edit profile</Link>
        <a v-if="user.profile_url" :href="user.profile_url">View profile</a>
        <Link v-if="page.props.moderation_waiting !== null" href="/moderation">
          Moderation<span v-if="page.props.moderation_waiting" class="badge">{{ page.props.moderation_waiting }}</span>
        </Link>
      </template>
    </nav>
  </header>

  <main class="site-main">
    <p v-if="page.flash.notice" class="flash notice">{{ page.flash.notice }}</p>
    <p v-if="page.flash.alert" class="flash alert">{{ page.flash.alert }}</p>
    <slot />
  </main>

  <footer class="site-footer">
    <Link href="/privacy">Privacy</Link>
    <a href="https://www.mrstebo.co.uk/series/building-glitterbox/">How it's built</a>
    <a href="https://github.com/mrstebo/glitterbox">Code</a>
  </footer>
</template>
