echo '{"a":[20,22]}' | jq '.a|add' | grep -x 42
