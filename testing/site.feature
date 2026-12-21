Feature: The admin answers, its accounts log in, and a list and a record work
  As the owner of the admin
  I want the login, each default account, a list and a record to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # The accounts are the default ones (cmd-tools-adminjs-cli.sh --add-users); a scenario logs in by a handle of the
  # users registry in cucumber.js, so no password is written here. It passes on an app built with --install
  # --add-users (the test app of the step pack).

  @critical
  Scenario: The admin answers with its login page
    Given I am an anonymous user
    When I go to "/admin"
    Then I should not be logged in

  Scenario: An editor logs in and out again
    Given I log in as "editor"
    Then I should be logged in as "editor"
    When I log out
    Then I should not be logged in

  Scenario Outline: Each default account logs in and sees the dashboard
    Given I am logged in as "<user>"
    When I open the dashboard
    Then the "Books" card should show "12"

    Examples:
      | user          |
      | administrator |
      | editor        |

  Scenario: A wrong password is refused
    When I try to log in as "editor" with a wrong password
    Then the login should be refused with "Wrong email and/or password"
    And I should not be logged in

  Scenario: The list of books finds a book
    Given I am logged in as "editor"
    When I open the "Books" list
    Then the list should count 12 records
    When I search the list for "tide"
    Then the list should have a row with:
      | Title  | A Map of Tides  |
      | Author | Ada Brightwater |

  Scenario: A book made, then deleted
    Given I am logged in as "administrator"
    And there is no "Books" record "Webship test site book"
    When I open the new "Books" form
    And I enter "Webship test site book" in the "Title" field
    And I choose "Ada Brightwater" in the "Author" field
    And I choose "Fiction" in the "Category" field
    And I choose "Draft" in the "Status" field
    And I enter "120" in the "Pages" field
    And I save the record
    Then I should see the success notice "Successfully created a new record"
    When I search the list for "Webship test site book"
    And I open the row "Webship test site book"
    And I run the "Delete" action
    And I confirm the action
    Then I should see the success notice "Successfully deleted given record"
