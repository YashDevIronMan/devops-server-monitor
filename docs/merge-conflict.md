# Git Merge Conflict Resolution

## 1. Objective

The objective was to demonstrate how Git handles merge conflicts when two branches modify the same file differently.

## 2. Branches Used

- `master`
- `feature/conflict-demo`

## 3. Conflict Creation

A file named `conflict-demo.txt` was created on both branches.

On the feature branch, the content was:

```text
Project Status: Development
```

On the master branch, the content was:

```text
Project Status: Production
```

Both branches contained different versions of the same file.

## 4. Conflict Detection

The following command was executed:

```bash
git merge feature/conflict-demo
```

Git reported:

```text
CONFLICT (add/add): Merge conflict in conflict-demo.txt
Automatic merge failed; fix conflicts and then commit the result.
```

This happened because both branches independently added a file with the same name but different contents.

## 5. Conflict Resolution

The conflicting file was opened and manually edited.

The final content was:

```text
Project Status: Production
Conflict Resolution: Changes reviewed and merged successfully.
```

The resolved file was staged and committed using:

```bash
git add conflict-demo.txt
git commit -m "Resolve merge conflict in project status"
```

## 6. Result

The merge conflict was successfully resolved.

Git allowed the changes to be committed after the conflicting content was manually reviewed and corrected.

## 7. Learning Outcome

This exercise demonstrated:
- Why Git merge conflicts occur.
- How to identify conflicting files.
- How to manually resolve conflicting changes.
- How to complete a merge after resolving conflicts.
