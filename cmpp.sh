#!/bin/bash

# ******************************************************************
# * Author: ohmycode-cn
# * Email: ohcode@163.com
# * Date: 2026-09-28
# * License: MIT
# * Copyright: (c) 2026 ohmycode-cn, all rights reserved.
# * Description: compile script to build rabbitlog
# * Bash Standard: Bash 5.3.0 +
# ******************************************************************

if [[ "${0}" != "${BASH_SOURCE[0]}" ]]; then
    echo -e "\033[31mERROR\033[0m: The standard safe practice is 'bash ${0}'"
    echo -e "\033[32mINFO\033[0m: You can obtain the usage instructions by executing \"bash ${0} --help\"!"
    return 1 &>/dev/null
fi

source .shared.sh

# Description:
#   This function prints the usage instructions and available options.
# Args:
#   None
# Returns:
#   None
# Echo:
#   Formatted usage text with option descriptions and examples.
function help_doc() {
    echo -e "${CYAN}Usage:${RESET}  bash ${0} [options]"
    echo -e ""
    echo -e "${CYAN}Description:${RESET}"
    echo -e "  Builds the ${WHITE}rabbitlog${RESET} project via CMake. Unit tests are enabled by"
    echo -e "  default; use ${WHITE}--off-unit-test${RESET} to produce a production binary."
    echo -e ""
    echo -e "${CYAN}Options:${RESET}"
    echo -e "  ${GREEN}--off-unit-test${RESET}               Disable unit tests and build a release binary."
    echo -e "  ${GREEN}--clear-build${RESET}                 Delete ${WHITE}build/*${RESET} before building."
    echo -e "  ${GREEN}--static${RESET}                      Static link the binary. Must be used with ${WHITE}--off-unit-test${RESET}."
    echo -e "  ${GREEN}--atomic${RESET}                      Open the optimization-parameter section. Everything after"
    echo -e "                          ${WHITE}--atomic${RESET} must be an optimization parameter (or end of args)."
    echo -e "  ${GREEN}--use-atomic-thread-spinlock${RESET}  Use atomic spinlock locking. Must appear after ${WHITE}--atomic${RESET}."
    echo -e "  ${GREEN}--help, -h${RESET}                    Show this help message and exit."
    echo -e ""
    echo -e "${CYAN}Examples:${RESET}"
    echo -e "  bash ${0}"
    echo -e "  bash ${0} --off-unit-test"
    echo -e "  bash ${0} --clear-build"
    echo -e "  bash ${0} --static --off-unit-test"
    echo -e "  bash ${0} --off-unit-test --atomic --use-atomic-thread-spinlock"
    echo -e "  bash ${0} --off-unit-test --atomic"
}

# Description:
#   This function builds the rabbitlog project via CMake.
#   By default, unit tests are enabled (UNIT_TEST=ON).
#   Pass --off-unit-test to build a production binary.
#   Pass --clear-build to delete build/* before building.
#   Pass --static to build a statically linked binary (requires --off-unit-test).
# Args:
#   --help, -h      - Optional. Show the help message and exit.
#   --off-unit-test - Optional. Disable unit tests and build release binary.
#   --clear-build   - Optional. Clear the build directory before building.
#   --static        - Optional. Static link the binary. Must be used with --off-unit-test.
#   --atomic        - Optional. Guard that opens the optimization-parameter
#                    section. Everything after --atomic must be optimization
#                    parameters (e.g. --use-atomic-thread-spinlock), or nothing.
#   --use-atomic-thread-spinlock - Optional. Use atomic spinlock locking.
#                    Must appear after --atomic.
# Returns:
#   0 on success, 1 on build failure.
# Echo:
#   Build progress and result messages.
function main() {
    local unit_test="ON"                        # default: unit test enabled
    local clear_build="OFF"                     # default: do not clear build directory
    local static_build="OFF"                    # default: dynamic link
    local atomic_mode="OFF"                     # default: atomic mode disabled
    local use_atomic_thread_spinlock_mode="OFF" # default: do not use atomic thread spinlock mode

    if [[ "${OS}" == "Windows_NT" ]]; then
        error "Current build script does not support Windows!"
        return 1 &>/dev/null
    fi

    while [[ $# -gt 0 ]]; do
        case "${1}" in
        --help | -h)
            help_doc
            return 0
            ;;
        --off-unit-test)
            unit_test="OFF"
            shift
            ;;
        --clear-build)
            clear_build="ON"
            shift
            ;;
        --static)
            static_build="ON"
            shift
            ;;
        --atomic)
            atomic_mode="ON"
            shift
            # --atomic is an ordering guard: from here on only optimization
            # parameters are accepted (or end of args). This prevents the
            # optimization parameters from being mixed up with other flags.
            while [[ $# -gt 0 ]]; do
                case "${1}" in
                --use-atomic-thread-spinlock)
                    use_atomic_thread_spinlock_mode="ON"
                    shift
                    ;;
                *)
                    error "After --atomic only optimization parameters are allowed (e.g. --use-atomic-thread-spinlock), got \"${1}\"!"
                    info "Example: bash ${0} --off-unit-test --atomic --use-atomic-thread-spinlock"
                    return 1 &>/dev/null
                    ;;
                esac
            done
            ;;
        --use-atomic-thread-spinlock)
            error "--use-atomic-thread-spinlock must appear after --atomic!"
            info "Example: bash ${0} --atomic --use-atomic-thread-spinlock"
            return 1 &>/dev/null
            ;;
        *)
            error "Unknown option \"${1}\"!"
            return 1 &>/dev/null
            ;;
        esac
    done

    if [[ "${static_build}" == "ON" && "${unit_test}" == "ON" ]]; then
        error "--static must be used together with --off-unit-test!"
        info "Example: bash ${0} --static --off-unit-test"
        return 1 &>/dev/null
    fi

    local build_dir="build"

    if [[ "${clear_build}" == "ON" ]]; then
        info "Build mode: Clearing build directory: ${build_dir}/*"
        rm -rf "${build_dir:?}"/*
        ls -lh "${build_dir:?}/"
    fi
    sleep 2

    if [[ "${unit_test}" == "ON" ]]; then
        info "Build mode: Debug (UNIT_TEST=ON)"
    else
        info "Build mode: Release (UNIT_TEST=OFF)"
    fi

    if [[ "${static_build}" == "ON" ]]; then
        info "Link mode: Static (STATIC=ON)"
    fi

    if [[ "${atomic_mode}" == "ON" ]]; then
        if [[ "${use_atomic_thread_spinlock_mode}" == "ON" ]]; then
            info "Atomic guard: ON, Lock mode: Spinlock (ATOMIC_THREAD_SPINLOCK_MODE=ON)"
        else
            info "Atomic guard: ON, Lock mode: std::mutex (default)"
        fi
    fi

    if [[ ! -f "CMakeLists.txt" ]]; then
        error "CMakeLists.txt not found. Please check the project directory: 'rabbitlog/CMakeLists.txt'"
        return 1 &>/dev/null
    fi

    info "Configuring CMake ..."

    if ! cmake -B "${build_dir}" -DUNIT_TEST="${unit_test}" -DSTATIC="${static_build}" -DATOMIC_THREAD_SPINLOCK_MODE="${use_atomic_thread_spinlock_mode}" 2>&1; then
        error "CMake configure failed."
        return 1 &>/dev/null
    fi

    ok "CMake configure done."
    info "Compiling ..."

    local nproc
    if command -v nproc &>/dev/null; then
        nproc=$(nproc)
    elif command -v sysctl &>/dev/null; then
        nproc=$(sysctl -n hw.ncpu 2>/dev/null || echo 4)
    else
        nproc=9
    fi

    if ! cmake --build "${build_dir}" -j "${nproc}" 2>&1; then
        error "Build failed."
        return 1 &>/dev/null
    fi

    ok "Build success."
    return 0
}

main "${@}"
exit ${?}
