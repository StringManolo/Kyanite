echo aaa > f
nvim --headless -u NONE -c '%s/aaa/nvim42/' -c 'wq' f
grep -x nvim42 f
