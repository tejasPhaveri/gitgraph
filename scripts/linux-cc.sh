#!/bin/bash
# Blood 0.0.23's Linux window backend uses an assembler directive for ELF
# .deplibs records. Opt in only for those translation units of the locked UI.
set -eu
ui=2d8c5fc9a8c72a319e504cd822a4dd6c45770d2f3694f727d7c91d4114fbfb63
if (( $# >= 2 )); then
    args=("$@")
    file=${args[-1]}
    if [[ ${args[-2]} == -- && $file == */"$ui"/linux/*.c ]]; then
        case "${file##*/}" in
            shell_linux.c|text_linux.c|wgpu_linux.c|a11y_linux.c|protocols_linux.c)
                set -- "${args[@]:0:${#args[@]}-2}" -fgnu-inline-asm -- "$file" ;;
        esac
    fi
fi
exec /usr/bin/clang-19 "$@"
