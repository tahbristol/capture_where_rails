import { Controller } from "@hotwired/stimulus"

// Fills in the visitor's position before the save form is sent.
export default class extends Controller {
  static targets = [ "latitude", "longitude", "button", "status" ]

  async locate(event) {
    if (this.located) return // The position is filled in, so let Turbo send the form.

    event.preventDefault()
    this.buttonTarget.disabled = true
    this.show("Finding your location…")
    try {
      const { coords } = await currentPosition()
      this.latitudeTarget.value = coords.latitude
      this.longitudeTarget.value = coords.longitude
      this.located = true
      this.show("Saving…")
      this.element.requestSubmit()
    } catch (error) {
      this.show(error.message, true)
      this.buttonTarget.disabled = false
    }
  }

  // The server's reply updates the list and the status text.
  finish({ detail: { success } }) {
    this.located = false
    this.buttonTarget.disabled = false
    if (success) this.element.reset()
  }

  offline() {
    this.show("We couldn't reach the server. Please check your connection.", true)
  }

  show(message, isError = false) {
    const text = document.createElement("span")
    text.textContent = message
    text.classList.toggle("field-error", isError)
    this.statusTarget.replaceChildren(text)
  }
}

function currentPosition() {
  return new Promise((resolve, reject) => {
    if (!navigator.geolocation) {
      reject(new Error("Your browser can't share its location."))
      return
    }
    navigator.geolocation.getCurrentPosition(
      resolve,
      (error) => reject(new Error(
        error.code === error.PERMISSION_DENIED
          ? "Please allow location access for this site, then try again."
          : "We couldn't find your location. Please try again."
      )),
      { enableHighAccuracy: true, timeout: 20000 }
    )
  })
}
