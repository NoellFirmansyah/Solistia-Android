#pragma once

#include <cstdlib>
#include <sys/system_properties.h>

inline int nx_android_api_level() {
    char value[PROP_VALUE_MAX] = {};
    if (__system_property_get("ro.build.version.sdk", value) <= 0)
        return 0;
    return std::atoi(value);
}
