// gen-interval-fixtures.c — generate ICU date-interval fixtures via the ICU4C C API.
//
// Local only: links against the system ICU4C (icui18n/icuio/icudata). Prints one
// JSON object per line to stdout: {"locale","timeZone","from","to","skeleton","expected"}.
//
// Usage: gen-interval-fixtures <skeleton> <locale> <tz> <from> <to>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unicode/udateintervalformat.h>
#include <unicode/ustring.h>
#include <unicode/utypes.h>

int main(int argc, char **argv) {
    if (argc < 6) {
        fprintf(stderr, "usage: %s <skeleton> <locale> <tz> <from> <to>\n", argv[0]);
        return 2;
    }
    const char *skeleton = argv[1];
    const char *locale = argv[2];
    const char *tz = argv[3];
    double from = atof(argv[4]) * 1000.0;
    double to = atof(argv[5]) * 1000.0;

    UErrorCode status = U_ZERO_ERROR;
    UChar skel[64];
    int32_t skelLen = 0;
    int32_t skelCap = 64;
    u_strFromUTF8(skel, skelCap, &skelLen, skeleton, -1, &status);
    UChar tzBuf[128];
    int32_t tzLen = 0;
    int32_t tzCap = 128;
    u_strFromUTF8(tzBuf, tzCap, &tzLen, tz, -1, &status);

    UDateIntervalFormat *fmt = udtitvfmt_open(locale, skel, skelLen, tzBuf, tzLen, &status);
    if (U_FAILURE(status) || fmt == NULL) {
        fprintf(stderr, "open failed: %d\n", status);
        return 1;
    }

    UChar result[512];
    int32_t resultCap = 512;
    int32_t resultLen = udtitvfmt_format(fmt, from, to, result, resultCap, NULL, &status);
    if (U_FAILURE(status)) {
        fprintf(stderr, "format failed: %d\n", status);
        udtitvfmt_close(fmt);
        return 1;
    }

    char expected[1024];
    u_strToUTF8(expected, sizeof(expected), NULL, result, resultLen, &status);
    // Escape the expected string for JSON (minimal: backslash, quote, control chars).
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
    printf("{\"locale\":\"%s\",\"timeZone\":\"%s\",\"from\":%s,\"to\":%s,\"skeleton\":\"%s\",\"expected\":\"%s\"}\n",
           locale, tz, argv[4], argv[5], skeleton, esc);

    udtitvfmt_close(fmt);
    return 0;
}