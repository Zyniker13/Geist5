// gen-relative-fixtures.c — generate ICU relative-time fixtures via the ICU4C C API.
//
// Local only: links against the system ICU4C (icui18n/icuio/icuuc/icudata). Prints one
// JSON object per line to stdout: {"locale","style","unit","offset","numeric","expected"}.
//
// Usage: gen-relative-fixtures <locale> <style> <unit> <offset>
//   style: long|short|narrow
//   unit:  year|quarter|month|week|day|hour|minute|second
//   offset: the amount (integer); the direction is future for positive, past for negative.
//
// The "numeric" flag selects ureldatefmt_formatNumeric (the numeric form, "in 5 days")
// vs ureldatefmt_format (the words form, "yesterday"/"tomorrow"/"last Sunday").
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unicode/ureldatefmt.h>
#include <unicode/ustring.h>
#include <unicode/utypes.h>

static URelativeDateTimeUnit unitFromName(const char *name) {
    if (strcmp(name, "year") == 0) return UDAT_REL_UNIT_YEAR;
    if (strcmp(name, "quarter") == 0) return UDAT_REL_UNIT_QUARTER;
    if (strcmp(name, "month") == 0) return UDAT_REL_UNIT_MONTH;
    if (strcmp(name, "week") == 0) return UDAT_REL_UNIT_WEEK;
    if (strcmp(name, "day") == 0) return UDAT_REL_UNIT_DAY;
    if (strcmp(name, "hour") == 0) return UDAT_REL_UNIT_HOUR;
    if (strcmp(name, "minute") == 0) return UDAT_REL_UNIT_MINUTE;
    if (strcmp(name, "second") == 0) return UDAT_REL_UNIT_SECOND;
    return UDAT_REL_UNIT_COUNT;
}

static UDateRelativeDateTimeFormatterStyle styleFromName(const char *name) {
    if (strcmp(name, "long") == 0) return UDAT_STYLE_LONG;
    if (strcmp(name, "short") == 0) return UDAT_STYLE_SHORT;
    if (strcmp(name, "narrow") == 0) return UDAT_STYLE_NARROW;
    return UDAT_STYLE_COUNT;
}

int main(int argc, char **argv) {
    if (argc < 5) {
        fprintf(stderr, "usage: %s <locale> <style> <unit> <offset> [numeric]\n", argv[0]);
        return 2;
    }
    const char *locale = argv[1];
    UDateRelativeDateTimeFormatterStyle style = styleFromName(argv[2]);
    URelativeDateTimeUnit unit = unitFromName(argv[3]);
    double offset = atof(argv[4]);
    int numeric = (argc > 5 && strcmp(argv[5], "numeric") == 0) ? 1 : 0;

    UErrorCode status = U_ZERO_ERROR;
    URelativeDateTimeFormatter *fmt = ureldatefmt_open(locale, NULL, style, UDISPCTX_CAPITALIZATION_FOR_STANDALONE, &status);
    if (U_FAILURE(status) || fmt == NULL) {
        fprintf(stderr, "open failed: %d\n", status);
        return 1;
    }

    UChar result[512];
    int32_t len;
    if (numeric) {
        len = ureldatefmt_formatNumeric(fmt, offset, unit, result, 512, &status);
    } else {
        len = ureldatefmt_format(fmt, offset, unit, result, 512, &status);
    }
    if (U_FAILURE(status)) {
        fprintf(stderr, "format failed: %d\n", status);
        ureldatefmt_close(fmt);
        return 1;
    }

    char expected[1024];
    u_strToUTF8(expected, sizeof(expected), NULL, result, len, &status);
    // Escape the expected string for JSON.
    char esc[2048];
    int ei = 0;
    for (int32_t i = 0; i < len && ei < (int)sizeof(esc) - 8; i++) {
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
    printf("{\"locale\":\"%s\",\"style\":\"%s\",\"unit\":\"%s\",\"offset\":%s,\"numeric\":%s,\"expected\":\"%s\"}\n",
           locale, argv[2], argv[3], argv[4], numeric ? "true" : "false", esc);

    ureldatefmt_close(fmt);
    return 0;
}