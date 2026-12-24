const http = require("node:http")

const PLACES = {
  "40.748400": { house_number: "350", road: "5th Avenue", city: "New York", state: "New York", postcode: "10118", country: "United States" },
  "40.722300": { house_number: "205", road: "East Houston Street", city: "New York", state: "New York", postcode: "10002", country: "United States" }
}

// Stands in for OpenStreetMap's address lookups. Latitude 0 has no address, and 1 is an outage.
exports.startFakeNominatim = (port) => {
  http.createServer((request, response) => {
    const latitude = new URL(request.url, "http://localhost").searchParams.get("lat")
    const address = PLACES[latitude]
    response.writeHead(latitude === "1.000000" ? 503 : 200, { "Content-Type": "application/json" })
    response.end(JSON.stringify(
      address ? { display_name: Object.values(address).join(", "), address } : { error: "Unable to geocode" }
    ))
  }).listen(port, "127.0.0.1")
}
