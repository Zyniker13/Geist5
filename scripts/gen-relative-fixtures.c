// gen-relative-fixtures.c — generate ICU relative-time fixtures via the ICU4C C API.
//
// Local only: links against the system ICU4C (icui18n/icuio/icuuc/icudata).
// Reads cases from stdin, one per line: "<locale> <style> <unit> <offset> <numeric>"
// where style is long|short|narrow, unit is year|quarter|month|week|day|hour|
// minute|second, offset is the integer amount, and numeric is "numeric" or "words".
// Prints one JSON object per line to stdout:
// {"locale","style","unit","offset","numeric","expected"}.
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
    (void)argc; (void)argv;
    char line[4096];
    while (fgets(line, sizeof(line), stdin)) {
        char locale[64], style[16], unit[16], offset[32], numericFlag[16];
        if (sscanf(line, "%63s %15s %15s %31s %15s", locale, style, unit, offset, numericFlag) != 5) {
            continue;
        }
        UDateRelativeDateTimeFormatterStyle styleEnum = styleFromName(style);
        URelativeDateTimeUnit unitEnum = unitFromName(unit);
        double offsetVal = atof(offset);
        int numeric = (strcmp(numericFlag, "numeric") == 0) ? 1 : 0;

        UErrorCode status = U_ZERO_ERROR;
        URelativeDateTimeFormatter *fmt = ureldatefmt_open(locale, NULL, styleEnum, UDISPCTX_CAPITALIZATION_FOR_STANDALONE, &status);
        if (U_FAILURE(status) || fmt == NULL) {
            continue;
        }

        UChar result[512];
        int32_t len;
        if (numeric) {
            len = ureldatefmt_formatNumeric(fmt, offsetVal, unitEnum, result, 512, &status);
        } else {
            len = ureldatefmt_format(fmt, offsetVal, unitEnum, result, 512, &status);
        }
        if (!U_FAILURE(status)) {
            UErrorCode escStatus = U_ZERO_ERROR;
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
                    u_strToUTF8(utf, sizeof(utf), NULL, one, 1, &escStatus);
                    for (int k = 0; utf[k] && ei < (int)sizeof(esc) - 8; k++) esc[ei++] = utf[k];
                }
            }
            esc[ei] = 0;
            printf("{\"locale\":\"%s\",\"style\":\"%s\",\"unit\":\"%s\",\"offset\":\"%s\",\"numeric\":\"%s\",\"expected\":\"%s\"}\n",
                   locale, style, unit, offset, numeric ? "true" : "false", esc);
        }
        ureldatefmt_close(fmt);
    }
    return 0;
}