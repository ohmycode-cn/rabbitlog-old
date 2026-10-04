// Author: ohmycode-cn
// Email: ohcode@163.com
// Date: 2026-10-03
// License: MIT
// Copyright: (c) 2026 ohmycode-cn, all rights reserved.

#include "log_config_loader.hpp"
#include "log_config_parser.hpp"
#include <filesystem>
#include <fstream>
#include <mutex>
#include <sstream>

namespace rbbl::configuration {

    Loader::Loader(const rbbl::type::str &fpath, const rbbl::type::str &fname) {
        m_fpath = fpath;
        m_fname = fname;
    }

    Loader::~Loader() {
        m_strmp.clear();
    }

    auto Loader::call(bool &flag, bool (Loader::*func)()) -> void {
        if (!flag) {
            return;
        }
        if (!(this->*func)()) {
            flag = false;
        }
    }

    auto Loader::init() -> bool {
        /**
         * SAFETY:
         * @brief This function check user transform parameter (fpath, fname) whether valid.
         * @brief This function body content is cross-platform.
         */
        if (m_fpath.empty() || m_fname.empty()) {
            return false;
        }
        return std::filesystem::exists(std::filesystem::path(m_fpath) / m_fname);
    }

    auto Loader::load() -> bool {
        /**
         * SAFETY:
         * @brief This function load log file content to memory.
         * @brief This function body content is cross-platform.
         */
        std::ifstream file(std::filesystem::path(m_fpath) / m_fname, std::ios::binary);
        if (!file.is_open()) {
            return false;
        }
        std::stringstream ss;
        ss << file.rdbuf();
        file.close();

        { // _start:
            /**
             * SAFETY:
             * @brief LogConfigParser is scoped to this block and destroyed at the closing brace;
             * it must not outlive the call to parser().
             */
            LogConfigParser parser;
            m_strmp = parser.parser(ss);
        }; // _endof;

        return true;
    }

    /**
     * SAFETY:
     * @notice INTERFACE CONTRACT
     *
     * @brief Thread safety:
     * This function itself is thread-safe.
     *
     * @brief Lifecycle:
     * This class is intentionally NOT a singleton. It is designed to be created, used,
     * and destroyed immediately; its lifetime must not match the lifetime of the program.
     *
     * @brief Requirements for callers and maintainers:
     * 1. The result returned by this function should be stored in a global static
     *    configuration table. If each thread keeps its own copy (e.g. Thread A loads
     *    configuration B0 while Thread C loads configuration B1), the configuration
     *    will diverge. This inconsistency may lead to confusing logging styles and
     *    even trigger unknown crashes.
     * 2. When configuring logs in Jenkins, do not arbitrarily change the original log
     *    writing path. Changing it is technically safe, but not recommended.
     * 3. The output of terminal log streams may be hot-reloaded as needed.
     *
     * Developed by ohmycode-cn/freecode-cn. All rights reserved (c) Revised on October 5, 2026
     */
    auto Loader::getter() -> rbbl::type::smp {

        std::lock_guard<std::mutex> lock(M_MTX_LOADER);

        /**
         * SAFETY:
         * @brief This function use strict mode, if any member function failed, it will return empty map.
         * @return rbbl::type::smp -> std::unordered_map<std::string, std::string>
         */
        rbbl::type::smp map;
        bool local_flag{true};
        call(local_flag, &Loader::init);
        call(local_flag, &Loader::load);
        if (!local_flag) {
            return {};
        }

        return m_strmp;
    }

} // namespace rbbl::configuration
