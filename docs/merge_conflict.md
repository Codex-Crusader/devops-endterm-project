# Merge conflict

This conflict was planned. Two branches changed the same lines at the end of `setup.sh`:

- `feature/security` added the SSH and firewall steps as steps 5 and 6.
- `feature/health-check` added the health check as step 5.

Pull request 1 (`feature/security`) merged first. Then pull request 2 had a conflict.

## Find the conflict

```
$ git switch feature/health-check
$ git merge main
Auto-merging setup.sh
CONFLICT (content): Merge conflict in setup.sh
Automatic merge failed; fix conflicts and then commit the result.
```

Git marked the two versions in `setup.sh` (shortened here):

```
<<<<<<< HEAD
echo "== 5. Schedule the health check"
...
echo "== 6. Test the app"
=======
echo "== 5. Disable SSH passwords"
...
echo "== 6. Set up the firewall"
...
echo "== 7. Test the app"
>>>>>>> main
```

## Fix the conflict

The server needs all of these steps, so I kept both versions.

1. I removed the three marker lines.
2. I put the steps in this order: SSH (5), firewall (6), health check (7), test (8).
3. I committed the result and pushed the branch.

```
$ git add setup.sh
$ git commit
$ git push
```

After that, pull request 2 merged without a conflict.
