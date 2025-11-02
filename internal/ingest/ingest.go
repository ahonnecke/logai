package ingest

import (
    "bufio"
    "io"
)

func FromReader(r io.Reader, ch chan<- string) error {
    defer close(ch)
    scanner := bufio.NewScanner(r)
    buf := make([]byte, 0, 1024*1024)
    scanner.Buffer(buf, 1024*1024)
    for scanner.Scan() {
        ch <- scanner.Text()
    }
    return scanner.Err()
}
