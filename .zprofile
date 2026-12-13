# Restore tool precedence after /etc/zprofile runs path_helper.
path=("${_dev_path[@]}" "${path[@]}")
unset _dev_path
