echo aaa > f
vim -es -u NONE -c '%s/aaa/vim42/' -c 'wq' f
grep -x vim42 f
