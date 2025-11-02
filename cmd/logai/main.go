package main

import (
    "context"
    "fmt"
    "os"
    "time"

    "logai/internal/group"
    "logai/internal/ingest"
    "logai/internal/llm"
    "logai/internal/model"
    "logai/internal/parse"
    "logai/internal/summarize"
)

func main() {
    lines := make(chan string, 100)
    go func() {
        if err := ingest.FromReader(os.Stdin, lines); err != nil {
            fmt.Fprintln(os.Stderr, "ingest error:", err)
        }
    }()

    var events []model.LogEvent
    for line := range lines {
        if ev, ok := parse.ParseLine(line); ok {
            events = append(events, ev)
        }
    }

    g := group.Grouper{Window: 10 * time.Second}
    groups := g.Group(events)

    client := llm.NewOpenAIClient()
    ctx := context.Background()

    for _, grp := range groups {
        summary, err := summarize.SummarizeGroup(ctx, client, grp)
        if err != nil {
            fmt.Fprintln(os.Stderr, "summarize error:", err)
            continue
        }
        fmt.Println("=== GROUP", grp.ID, "===")
        fmt.Println(summary)
        fmt.Println()
    }
}
