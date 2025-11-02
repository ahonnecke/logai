package summarize

import (
    "context"
    "strings"

    "logai/internal/model"
    "logai/internal/llm"
)

const systemPrompt = `You are a senior SRE helping to diagnose problems from application logs.
Return concise, actionable diagnostics. Prefer root cause, scope, impact, and next steps.`

func SummarizeGroup(ctx context.Context, c llm.Client, g model.EventGroup) (string, error) {
    var b strings.Builder
    b.WriteString("Here are the logs for one incident:\n")
    for _, ev := range g.Events {
        b.WriteString(ev.Timestamp.Format("15:04:05"))
        b.WriteString(" ")
        if ev.Level != "" {
            b.WriteString(ev.Level)
            b.WriteString(" ")
        }
        if ev.Service != "" {
            b.WriteString("[")
            b.WriteString(ev.Service)
            b.WriteString("] ")
        }
        b.WriteString(ev.Message)
        b.WriteString("\n")
    }
    b.WriteString("\nPlease summarize:\n- What likely happened\n- Which component is at fault\n- Severity (low/med/high)\n- Concrete next steps (short)\n")

    return c.Chat(ctx, systemPrompt, b.String())
}
