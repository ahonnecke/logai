package llm

import (
    "bytes"
    "context"
    "encoding/json"
    "net/http"
    "os"
)

type Client interface {
    Chat(ctx context.Context, system, user string) (string, error)
}

type OpenAIClient struct {
    Endpoint string
    Model    string
    APIKey   string
    Client   *http.Client
}

func NewOpenAIClient() *OpenAIClient {
    return &OpenAIClient{
        Endpoint: "https://api.openai.com/v1/chat/completions",
        Model:    "gpt-4o-mini",
        APIKey:   os.Getenv("OPENAI_API_KEY"),
        Client:   http.DefaultClient,
    }
}

func (c *OpenAIClient) Chat(ctx context.Context, system, user string) (string, error) {
    body := map[string]any{
        "model": c.Model,
        "messages": []map[string]string{
            {"role": "system", "content": system},
            {"role": "user", "content": user},
        },
    }
    b, _ := json.Marshal(body)
    req, _ := http.NewRequestWithContext(ctx, http.MethodPost, c.Endpoint, bytes.NewReader(b))
    req.Header.Set("Authorization", "Bearer "+c.APIKey)
    req.Header.Set("Content-Type", "application/json")

    resp, err := c.Client.Do(req)
    if err != nil {
        return "", err
    }
    defer resp.Body.Close()

    var out struct {
        Choices []struct {
            Message struct {
                Content string `json:"content"`
            } `json:"message"`
        } `json:"choices"`
    }
    if err := json.NewDecoder(resp.Body).Decode(&out); err != nil {
        return "", err
    }
    if len(out.Choices) == 0 {
        return "", nil
    }
    return out.Choices[0].Message.Content, nil
}
