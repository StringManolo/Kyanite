mkdir d
printf 'github_token = "ghp_%s"\n' "R4nd0mT3stK3yQ7wZx9LmB2vN6cH8jD1sF5g" > d/conf
rc=0; gitleaks detect --no-git --source d || rc=$?
test $rc -eq 1
