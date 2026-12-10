The refactoring standard: one line per choice, its reason and the issue it came from. `check-it`'s refactoring reviewer reads it; `ask-it` adds a line only where the person keeps it.

- A repository fact, such as which tests guard an invariant, is written once in its map note; ADRs and other docs link to that note, since copies in several places go stale together (#38).
- Test setup code copied a third time moves into a helper in that folder's fixture file, since the copies had already drifted in how they build paths (#38).
- A private helper that only guards null before calling another is folded into that helper, which takes the nullable input itself, since one rule should be read in one function (#48).
