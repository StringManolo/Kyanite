git init -q /tmp/g && cd /tmp/g && echo x > f && git add f && git -c user.name=t -c user.email=t@t commit -qm t && git log --oneline | grep -q t
