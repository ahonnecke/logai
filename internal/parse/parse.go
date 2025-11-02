package parse

import (
    "encoding/json"
    "regexp"
    "strings"
    "time"

    "logai/internal/model"
)

var plainLogRe = regexp.MustCompile(`^(?P<ts>\S+)\s+(?P<level>[A-Z]+)\s+(?P<msg>.+)$`)

func ParseLine(line string) (model.LogEvent, bool) {
    var m map[string]any
    if err := json.Unmarshal([]byte(line), &m); err == nil {
        return fromJSON(line, m), true
    }

    if mm := plainLogRe.FindStringSubmatch(line); mm != nil {
        ts, _ := time.Parse(time.RFC3339, mm[1])
        return model.LogEvent{
            Raw:       line,
            Timestamp: ts,
            Level:     mm[2],
            Message:   mm[3],
        }, true
    }

    return model.LogEvent{
        Raw:     line,
        Message: strings.TrimSpace(line),
    }, true
}

func fromJSON(raw string, m map[string]any) model.LogEvent {
    ts := time.Now()
    if v, ok := m["ts"].(string); ok {
        if parsed, err := time.Parse(time.RFC3339, v); err == nil {
            ts = parsed
        }
    }
    level, _ := m["level"].(string)
    msg, _ := m["msg"].(string)
    if msg == "" {
        msg, _ = m["message"].(string)
    }
    trace, _ := m["trace_id"].(string)
    if trace == "" {
        trace, _ = m["request_id"].(string)
    }

    return model.LogEvent{
        Raw:       raw,
        Timestamp: ts,
        Level:     level,
        Message:   msg,
        TraceID:   trace,
        Fields:    m,
    }
}
