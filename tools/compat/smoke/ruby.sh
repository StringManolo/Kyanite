ruby -rjson -e 'puts JSON.parse(%q([20,22])).sum' | grep -x 42
