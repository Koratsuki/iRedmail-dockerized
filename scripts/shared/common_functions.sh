#!/bin/bash
# Common functions shared across all iRedMail containers.

LOG_FLAG="[iRedMail]"

LOG() {
    echo -e "\e[32m${LOG_FLAG}\e[0m $@"
}

LOG_ERROR() {
    echo -e "\e[31m${LOG_FLAG} ERROR:\e[0m $@" >&2
}

LOG_WARNING() {
    echo -e "\e[33m${LOG_FLAG} WARNING:\e[0m $@"
}

CMD_SED="sed -i -e"
CMD_PERL="perl -pi -e"

RANDOM_PASSWORD='eval </dev/urandom tr -dc A-Za-z0-9 | (head -c $1 &>/dev/null || head -c 30)'

require_non_empty_var() {
    _var="$1"
    _value="$2"
    if [[ X"${_value}" == X'' ]]; then
        LOG_ERROR "Variable ${_var} can not be empty."
        exit 255
    fi
}

touch_files() {
    _user="${1}"
    _group="${2}"
    _mode="${3}"
    shift 3
    for _f in "$@"; do
        touch "${_f}"
        chown "${_user}:${_group}" "${_f}"
        chmod "${_mode}" "${_f}"
    done
}

create_log_dir() {
    _dir="${1}"
    [[ -d "${_dir}" ]] || mkdir -p "${_dir}"
    chown syslog:adm "${_dir}"
}

create_log_file() {
    _file="${1}"
    [[ -f "${_file}" ]] || touch "${_file}"
    chown syslog:adm "${_file}"
}

update_py_conf() {
    _conf="$1"
    _var="$2"
    _value="$3"
    _type="$4"

    if [ X"${_type}" == X'bool' -o X"${_type}" == X'int' ]; then
        ${CMD_SED} "s#^\(${_var} =\).*#\1 ${_value}#g" "${_conf}"
    elif [ X"${_type}" == X'list' ]; then
        ${CMD_SED} "s#^\(${_var} =\).*#\1 ['${_value}']#g" "${_conf}"
    else
        ${CMD_SED} "s#^\(${_var} =\).*#\1 '${_value}'#g" "${_conf}"
    fi
}
