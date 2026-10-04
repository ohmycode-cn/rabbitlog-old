// Author: ohmycode-cn
// Email: ohcode@163.com
// Date: 2026-10-03
// License: MIT
// Copyright: (c) 2026 ohmycode-cn, all rights reserved.

#include "log_config_parser.hpp"
#include "type.hpp"
#include "tokens.hpp"
#include <sstream>
#include <string>

namespace rbbl::configuration {

    auto LogConfigParser::get_effect_buffer(std::stringstream &ss, std::stringstream &ssbuff) -> void {
        /**
         * @brief Filter out comment lines.
         * @brief SAFETY: ss is taken by non-const reference and is CONSUMED by
         * std::getline; the caller must not rely on its read position afterwards.
         * The underlying string stays accessible via ss.str() if needed.
         */
        std::string line;
        std::string comment{rbbl::tks::idt::oth::G_COMMENT};
        while (std::getline(ss, line)) {
            /**
             * @brief Skip leading blanks, then drop empty lines and comment lines.
             */
            const auto pos = line.find_first_not_of(" \t\r");
            if (pos == std::string::npos) {
                continue;
            }
            if (line.compare(pos, comment.size(), comment) == 0) {
                continue;
            }
            ssbuff << line << rbbl::tks::idt::oth::G_NEXT_LINE;
        }
    }

    auto LogConfigParser::handle(std::stringstream &ss) -> rbbl::type::smp {
        std::stringstream ssbuff;
        get_effect_buffer(ss, ssbuff);
        rbbl::type::smp map;
        { // _start:
            std::string line;
            while (std::getline(ssbuff, line)) {
                const auto eq = line.find(rbbl::tks::cfg::val::G_EQUAL);
                if (eq == std::string::npos) {
                    continue;
                }
                map[line.substr(0, eq)] = line.substr(eq + 1);
            }
        } // _endof;
        return map;
    }

    auto LogConfigParser::parser(std::stringstream &ss) -> rbbl::type::smp {
        /**
         * SAFETY:
         * ss.str() is not empty. trunc and return empty map.
         */
        if (ss.str().empty()) {
            rbbl::type::smp empty_map;
            return empty_map;
        }
        return handle(ss);
    }
} // namespace rbbl::configuration
