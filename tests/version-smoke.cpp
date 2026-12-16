// The version the app shows (About, the log) is the one the repository gives, passed in by the test scripts.
//   version-smoke 1.0.114
#include "ptzcore.h"

#include <cstdio>
#include <string>

int main(int argc, char **argv) {
    const std::string wanted = argc > 1 ? argv[1] : "";
    const std::string shown = ptz_core_version();  // what About shows
    const bool ok = !wanted.empty() && shown == wanted;
    std::printf("%s About shows version %s, the repository gives %s\n", ok ? "ok:  " : "FAIL:", shown.c_str(), wanted.c_str());
    return ok ? 0 : 1;
}
