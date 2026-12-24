import { PASSWORD, newEmail } from "../support/commands"

const logIn = (email, password) => {
  cy.get("[name=email]").clear().type(email)
  cy.get("[name=password]").clear().type(password)
  cy.contains("button", "Log in").click()
}

describe("Accounts", () => {
  it("signs up, logs out and logs back in", () => {
    const email = newEmail()
    cy.visit("/")
    cy.location("pathname").should("eq", "/signup")
    cy.get("#user_email").type(email)
    cy.get("#user_password").type(PASSWORD)
    cy.get("#user_password_confirmation").type("something else")
    cy.contains("button", "Sign up").click()
    cy.contains(".field-error", "Password confirmation doesn't match Password")

    cy.get("#user_password").type(PASSWORD)
    cy.get("#user_password_confirmation").type(PASSWORD)
    cy.contains("button", "Sign up").click()
    cy.contains(".alert", `Account created for ${email}.`)
    cy.location("pathname").should("eq", "/locations")

    cy.get("[aria-label='Log out']").click() // Cypress accepts the "are you sure?" box
    cy.location("pathname").should("eq", "/login")
    cy.visit("/locations")
    cy.contains(".alert", "Please log in first.")

    logIn(email, PASSWORD)
    cy.contains(".alert", `Welcome back, ${email}!`)
  })

  it("stays logged in when logging out is cancelled", () => {
    cy.signUp()
    cy.visit("/locations")
    cy.on("window:confirm", () => false)
    cy.get("[aria-label='Log out']").click()
    cy.reload()
    cy.location("pathname").should("eq", "/locations")
  })

  it("refuses a wrong password, then too many attempts", () => {
    cy.visit("/login")
    for (let attempt = 1; attempt <= 10; attempt++) {
      cy.intercept("POST", "/login").as(`attempt${attempt}`)
      logIn("nobody@example.com", "wrong password")
      cy.wait(`@attempt${attempt}`).its("response.statusCode").should("eq", 422)
      cy.contains(".alert", "Login unsuccessful. Please check your email and password.")
      cy.get("[name=password]").should("have.value", "")
    }
    logIn("nobody@example.com", "wrong password")
    cy.contains("Too many attempts. Please wait a while and try again.")
  })
})
