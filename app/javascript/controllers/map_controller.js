import { Controller } from "@hotwired/stimulus"
import "leaflet" // sets window.L

// Draws a pin for each place. Each place is a <template> holding its postcard.
export default class extends Controller {
  static targets = [ "place" ]

  connect() {
    const places = this.placeTargets.map((template) => ({
      template,
      position: [ Number(template.dataset.latitude), Number(template.dataset.longitude) ]
    }))

    this.map = L.map(this.element)
    L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
      maxZoom: 19,
      attribution: '© <a href="https://www.openstreetmap.org/copyright">OpenStreetMap contributors</a>'
    }).addTo(this.map)
    // Pins only get their elements once the map has a view.
    this.map.fitBounds(places.map(({ position }) => position), { padding: [ 40, 40 ], maxZoom: 16 })

    places.forEach(({ template, position }) => this.addPin(template, position))
  }

  disconnect() {
    this.map.remove()
  }

  addPin(template, position) {
    const { street } = template.dataset
    const pin = L.marker(position, {
      icon: L.divIcon({ className: "map-mark", iconSize: [ 30, 30 ] }),
      title: street,
      riseOnHover: true
    }).addTo(this.map)
    pin.getElement().setAttribute("aria-label", street)

    const popup = document.createElement("div")
    popup.append(template.content.cloneNode(true))
    pin.bindPopup(popup, { minWidth: 260, maxWidth: 300, offset: [ 0, -8 ] })
  }
}
