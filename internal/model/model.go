package model

import "time"

type LogEvent struct {
    Raw        string                 `json:"raw"`
    Timestamp  time.Time              `json:"timestamp"`
    Level      string                 `json:"level"`
    Service    string                 `json:"service"`
    Message    string                 `json:"message"`
    TraceID    string                 `json:"trace_id"`
    Fields     map[string]any         `json:"fields,omitempty"`
}

type EventGroup struct {
    ID        string       `json:"id"`
    Events    []LogEvent   `json:"events"`
    StartTime time.Time    `json:"start_time"`
    EndTime   time.Time    `json:"end_time"`
}
