---
name: adminjs-scenarios
description: Write webship-js scenarios for an AdminJS admin panel app in the Webship Workspace from phrases that exist — the AdminJS step pack's steps by area (the sign-in page and who is signed in, the dashboard and the sidebar, resource lists with their search, filters, sort, pages, rows and row actions, the new and edit forms with their pickers and errors, the record page and its actions, an action of the resource's own with its question, selected rows deleted at once, the notices), the handles of the users registry, the traps found on a real admin, and four features that pass on an app built with the test app and the default accounts. Use when writing or fixing a scenario for an AdminJS app, choosing a step for a list, a form or an action, or turning a manual check of a role into a feature.
---

# adminjs-scenarios

Scenarios for an app built with the AdminJS plugin (`bash cmd-adminjs-project.sh <site> --install --add-users`, the
test app of the step pack served in production mode) in a container-based workspace (DDEV by default), tested with
webship-js and `@webship-js/adminjs-steps` once `bash cmd-tools-testing.sh <site>` set the project up. Every phrase
below exists in the pack or in webship-js; a scenario names no platform.

## The accounts

Log in by a handle of the users registry in `cucumber.js`: `administrator` (everything: deletes, "Delete all", the
Publish and Unpublish actions) and `editor` (creates and edits records; may not delete one or run those actions). The
registry maps each handle to the email the sign-in page asks for. Never write a password; never create or delete an
account in a suite.

## The session and the frame

```gherkin
Given I log in as "editor"
Given I am logged in as "administrator"
When I try to log in as "editor" with a wrong password
When I try to log in with the email "nobody@example.com" and the password "Not-the-password-1"
Then the login should be refused with "Wrong email and/or password"
Then I should be logged in as "editor"
Then I should not be logged in
When I log out
When I open the dashboard
Then the "Drafts" card should show "3"
When I open the "Books" list
When I open "Authors" from the sidebar
Then I should see the success notice "Successfully created a new record"
Then I should see the error notice "There are validation errors - check them out below"
When I close the notice "The book was published."
Then the admin should ask "Do you really want to remove this item?"
When I confirm the action
When I cancel the action
```

## Lists

```gherkin
When I search the list for "tide"
When I filter the list by "Status" with "Draft"
When I filter the list by "Author" with "Basil Fernwood"
When I reset the filters
When I sort the list by "Pages" descending
Then the list should be sorted by "Pages" descending
Then the list should count 12 records
Then the list should show 10 rows
When I go to page 2 of the list
Then the list should have a row with:
  | Title  | A Map of Tides  |
  | Author | Ada Brightwater |
When I open the row "Salt and Iron"
When I choose the "Publish" action of the row "Winter Letters"
When I select the row "Small Stars"
When I select all the rows
Then the selection should count 2 rows
When I delete the selected rows
```

## Forms and records

```gherkin
Given there is no "Books" record "Webship Test Book"
When I open the new "Books" form
When I enter "Webship Test Book" in the "Title" field
When I choose "Basil Fernwood" in the "Author" field
When I choose "Draft" in the "Status" field
Then the "Author" field should hold "Basil Fernwood"
When I save the record
Then the "Pages" field should show the error "Pages must be 1 or more."
Then the "Summary" field should not show an error
Then the record should show "Science" as the "Category"
When I run the "Edit" action
Then the page should not offer the "Delete" action
```

## Traps found on a real admin

- After a save the admin opens the list, sorted by id: a new record is on the last page. Search the list for it, then
  open its row to read it.
- The filter drawer stays open after "Apply changes"; the pack's steps close it. A search is the filter of the field
  the records are named by.
- The pickers (a reference, a list of values) are not the browser's own lists: `I choose "…" in the "…" field` types
  and picks the option as a person does; `I enter` refuses a picker.
- Required fields carry the browser's own `required`: an empty one keeps the form back and the admin says nothing.
  The admin's own errors show for the rest (a title taken, too few pages).
- The question before an action is not a browser dialog: `I confirm the action` / `I cancel the action`, not
  webship-js's dialog steps.
- A notice closes itself after a few seconds: check it right after the step that made it.
- An account that may not run an action is not offered it: test that with `the page should not offer the "…" action`.

## Examples

- [`examples/session.feature`](examples/session.feature): signing in and out, a wrong password, an unknown account, the sidebar.
- [`examples/lists.feature`](examples/lists.feature): counts and pages, a search, filters by a value and by a reference, the sort.
- [`examples/records.feature`](examples/records.feature): a record made with its pickers, edited, deleted, the errors of a form, a delete cancelled.
- [`examples/actions.feature`](examples/actions.feature): the Publish and Unpublish actions with their question, an action cancelled, two records deleted at once, what an editor is not offered.

Copy them into `tests/features/` of a project of an app built with `--install --add-users` and run them:

```bash
bash cmd-tools-testing.sh <site> --run --path tests/features/session.feature
```

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For AdminJS.** Start with `ch07-waiting-dynamic-content.md` (waiting on the app's own signals, never on the clock),
  `ch10-authentication-authorization.md` (logins, refusals and what each role may do) and
  `ch06-form-testing-recipes.md` (the fields, messages and buttons of a form).
