echo kyanite > /tmp/a && gzip -c /tmp/a > /tmp/a.gz && gzip -dc /tmp/a.gz | grep -q kyanite
