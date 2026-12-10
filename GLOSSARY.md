# Glossary

**Team**: All the agents working on a project on the user's behalf. It has two sides: the spec side (PM, Advisor, Designer), which turns the user's ideas into Tickets, and the engineering side (Engineers, Reviewer), which turns Tickets into merged pull requests.

**Soul**: An agent's lasting identity: its name, role, values, working style and what it pushes back on. It decides how the agent makes decisions, not just its tone.
_Avoid_: persona, personality (unless you mean only tone)

**Memory**: What an agent has learned about the user and the project over time. Each agent has its own, separate from its Soul.

**PM**: The project manager agent. Interviews the user, together with the Advisor, until an idea becomes a Spec, and turns approved Specs into Tickets. Does not assign Tickets to Engineers.

**Advisor**: The technical voice of the spec side. Joins the PM in interviewing the user, asking how to build an idea: architecture, feasibility, risks and conflicts with past decisions. The PM asks what and why.

**Spec**: A written description of what to build, produced from a conversation with the user. Nothing becomes Tickets until the user approves the Spec.

**Designer**: An agent that turns an approved Spec that adds or changes screens into Variants, stores the chosen design in Penpot and builds a Prototype for the user to approve.

**Variant**: One of several alternative designs for the same Spec, shown to the user so they can pick one.

**Prototype**: A throwaway, clickable version of the chosen design, used only to approve it before Tickets are made.

**Ticket**: A GitHub issue small enough to become one small, easy-to-review pull request. Made from an approved Spec.
_Avoid_: task, story

**Engineer**: An agent that picks up Tickets, agreeing with the other Engineers on who takes which so no two work on the same thing, and turns each one into a pull request.

**Quality pass**: The fixed checks an Engineer runs on its change before opening the pull request, fixing the findings of each.

**Reviewer**: An agent that takes the user's feedback on a pull request and gets the pull request's author to act on it.

**Knowledge base**: Everything written down about one project: its context, vocabulary, decisions, research, Specs and their discussion. The Team writes it as part of its normal work, and agents look things up there before asking the user. The user's own preferences and conventions are not part of it; those are shared across all projects.
_Avoid_: wiki, docs (for the whole of it)

**Meeting**: A live voice conversation between the user and one or more agents.
