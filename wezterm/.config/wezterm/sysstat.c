// Prints one line for the WezTerm tab bar: idle_ticks total_ticks free_kb total_kb
// Ticks are cumulative since boot. .wezterm.lua gets CPU % from the difference between two calls.
// Build: gcc -O2 -s -o sysstat.exe sysstat.c
#include <windows.h>
#include <stdio.h>

static unsigned long long ticks(FILETIME t) {
    return ((unsigned long long)t.dwHighDateTime << 32) | t.dwLowDateTime;
}

int main(void) {
    FILETIME idle, kernel, user;
    MEMORYSTATUSEX mem = { .dwLength = sizeof mem };
    if (!GetSystemTimes(&idle, &kernel, &user) || !GlobalMemoryStatusEx(&mem)) return 1;
    // Kernel time already includes idle time.
    printf("%llu %llu %llu %llu\n", ticks(idle), ticks(kernel) + ticks(user),
           mem.ullAvailPhys / 1024, mem.ullTotalPhys / 1024);
    return 0;
}
