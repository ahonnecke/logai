package group

import (
    "fmt"
    "time"

    "logai/internal/model"
)

type Grouper struct {
    Window time.Duration
}

func (g Grouper) Group(events []model.LogEvent) []model.EventGroup {
    groupsByID := make(map[string]*model.EventGroup)
    var noTrace []model.LogEvent

    for _, ev := range events {
        if ev.TraceID != "" {
            grp, ok := groupsByID[ev.TraceID]
            if !ok {
                grp = &model.EventGroup{ID: ev.TraceID}
                groupsByID[ev.TraceID] = grp
            }
            grp.Events = append(grp.Events, ev)
        } else {
            noTrace = append(noTrace, ev)
        }
    }

    timedGroups := make([]model.EventGroup, 0)
    for _, ev := range noTrace {
        bucketID := ev.Timestamp.Truncate(g.Window).Format(time.RFC3339)
        found := false
        for i := range timedGroups {
            if timedGroups[i].ID == bucketID {
                timedGroups[i].Events = append(timedGroups[i].Events, ev)
                found = true
                break
            }
        }
        if !found {
            timedGroups = append(timedGroups, model.EventGroup{
                ID:     fmt.Sprintf("time:%s", bucketID),
                Events: []model.LogEvent{ev},
            })
        }
    }

    res := make([]model.EventGroup, 0, len(groupsByID)+len(timedGroups))
    for _, g := range groupsByID {
        res = append(res, *g)
    }
    res = append(res, timedGroups...)
    return res
}
