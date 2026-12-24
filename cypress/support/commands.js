export const PASSWORD = "correct horse battery"

export const EMPIRE_STATE = [ 40.7484, -73.9857 ]
export const KATZS_DELI = [ 40.7223, -73.9874 ]
export const OPEN_SEA = [ 0, 0 ]
export const LOOKUP_OUTAGE = [ 1, 1 ]

export const newEmail = () => `person-${Cypress._.random(1e12)}@example.com`

// Creates an account and logs in, without going through the form.
Cypress.Commands.add("signUp", (email = newEmail()) => {
  cy.get("@visitor").then((visitor) => {
    const headers = { "X-Test-Visitor": visitor }
    cy.request({ url: "/signup", headers }).then(({ body }) => {
      const token = Cypress.$(Cypress.$.parseHTML(body)).find("[name=authenticity_token]").val()
      cy.request({
        method: "POST", url: "/signup", headers, form: true,
        body: {
          authenticity_token: token,
          "user[email]": email, "user[password]": PASSWORD, "user[password_confirmation]": PASSWORD
        }
      })
    })
  })
})

Cypress.Commands.add("saveLocation", (place, note = "") => {
  cy.standAt(...place)
  if (note) cy.get("#note").clear().type(note, { parseSpecialCharSequences: false })
  cy.contains("button", "Save location").click()
})
