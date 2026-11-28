// The only JavaScript on a Glitterbox profile.
//
// <now-playing> starts as a plain link to the song. This swaps it for a Play
// button, and only creates the player when someone presses it, so nothing loads
// from YouTube or Spotify until they ask. The embed URL was built on the server
// from an allowlist (see NowPlaying), and the profile's Content Security Policy
// only lets frames come from those two services anyway.
class NowPlaying extends HTMLElement {
  connectedCallback() {
    const button = document.createElement("button")
    button.type = "button"
    button.className = "play"
    button.textContent = `▶ Play on ${this.dataset.service}`
    button.addEventListener("click", () => this.play(), { once: true })
    this.replaceChildren(button)
  }

  play() {
    const player = document.createElement("iframe")
    player.src = this.dataset.embedUrl
    player.title = `${this.dataset.service} player`
    player.allow = "autoplay; encrypted-media; fullscreen; picture-in-picture"
    player.dataset.service = this.dataset.service
    this.replaceChildren(player)
  }
}

customElements.define("now-playing", NowPlaying)
