// gen-interval-fixtures.c — generate ICU date-interval fixtures via the ICU4C C API.
//
// Local only: links against the system ICU4C (icui18n/icuio/icuuc/icudata).
// Reads cases from stdin, one per line: "<skeleton> <locale> <tz> <from> <to>"
// (instants in SECONDS since 1970). Prints one JSON object per line to stdout:
// {"locale","timeZone","instant","to","skeleton","expected"} where "instant" is
// the from-instant and "to" the to-instant (both as strings, so the harness's
// string detail parser captures them).
//
// The ICU4C udtitvfmt_format takes the dates in MILLISECONDS, so the seconds are
// multiplied by 1000.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unicode/udateintervalformat.h>
#include <unicode/ustring.h>
#include <unicode/utypes.h>

static void emit(const char *locale, const char *tz, const char *from,
                 const char *to, const char *skeleton, const UChar *result,
                 int32_t resultLen) {
    UErrorCode status = U_ZERO_ERROR;
    char expected[1024];
    u_strToUTF8(expected, sizeof(expected), NULL, result, resultLen, &status);
    char esc[2048];
    int ei = 0;
    for (int32_t i = 0; i < resultLen && ei < (int)sizeof(esc) - 8; i++) {
        UChar c = result[i];
        if (c == '"' || c == '\\') { esc[ei++] = '\\'; esc[ei++] = (char)c; }
        else if (c == '\n') { esc[ei++] = '\\'; esc[ei++] = 'n'; }
        else if (c == '\r') { esc[ei++] = '\\'; esc[ei++] = 'r'; }
        else if (c < 0x20) { ei += sprintf(esc + ei, "\\u%04x", c); }
        else {
            UChar one[1] = {c};
            char utf[8];
            u_strToUTF8(utf, sizeof(utf), NULL, one, 1, &status);
            for (int k = 0; utf[k] && ei < (int)sizeof(esc) - 8; k++) esc[ei++] = utf[k];
        }
    }
    esc[ei] = 0;
    printf("{\"locale\":\"%s\",\"timeZone\":\"%s\",\"instant\":\"%s\",\"to\":\"%s\",\"skeleton\":\"%s\",\"expected\":\"%s\"}\n",
           locale, tz, from, to, skeleton, esc);
}

int main(int argc, char **argv) {
    (void)argc; (void)argv;
    char line[4096];
    while (fgets(line, sizeof(line), stdin)) {
        // Parse: skeleton locale tz from to
        char skeleton[64], locale[64], tz[128], from[64], to[64];
        if (sscanf(line, "%63s %63s %127s %63s %63s", skeleton, locale, tz, from, to) != 5) {
            continue;
        }
        double fromSec = atof(from);
        double toSec = atof(to);

        UErrorCode status = U_ZERO_ERROR;
        UChar skel[64]; int32_t skelLen = 0;
        u_strFromUTF8(skel, 64, &skelLen, skeleton, -1, &status);
        if (U_FAILURE(status)) { continue; }
        UChar tzBuf[128]; int32_t tzLen = 0;
        status = U_ZERO_ERROR;
        u_strFromUTF8(tzBuf, 128, &tzLen, tz, -1, &status);
        if (U_FAILURE(status)) { continue; }

        status = U_ZERO_ERROR;
        UDateIntervalFormat *fmt = udtitvfmt_open(locale, skel, skelLen, tzBuf, tzLen, &status);
        if (U_FAILURE(status) || fmt == NULL) {
            continue;
        }
        UChar result[512];
        int32_t resultCap = 512;
        // The ICU4C dates are in MILLISECONDS.
        int32_t resultLen = udtitvfmt_format(fmt, fromSec * 1000.0, toSec * 1000.0,
                                             result, resultCap, NULL, &status);
        if (!U_FAILURE(status)) {
            emit(locale, tz, from, to, skeleton, result, resultLen);
        }
        udtitvfmt_close(fmt);
    }
    return 0;
}