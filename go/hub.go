package main

import (
	"encoding/json"
	"net/http"
	"sync"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/gorilla/websocket"
)

// Hub keeps the clients subscribed to topic "bench" and fans out pings.
type Hub struct {
	mu      sync.RWMutex
	clients map[*client]struct{}
	up      websocket.Upgrader
}

type client struct {
	conn *websocket.Conn
	send chan *websocket.PreparedMessage
}

type frame struct {
	Event string          `json:"event"`
	Data  json.RawMessage `json:"data"`
}

func newHub() *Hub {
	return &Hub{
		clients: map[*client]struct{}{},
		up:      websocket.Upgrader{ReadBufferSize: 1024, WriteBufferSize: 1024, CheckOrigin: func(*http.Request) bool { return true }},
	}
}

func (h *Hub) publish(t float64) {
	b, _ := json.Marshal(gin.H{"event": "ping", "data": gin.H{"t": t}})
	pm, err := websocket.NewPreparedMessage(websocket.TextMessage, b)
	if err != nil {
		return
	}
	h.mu.RLock()
	for c := range h.clients {
		select {
		case c.send <- pm:
		default: // slow consumer: drop
		}
	}
	h.mu.RUnlock()
}

func (h *Hub) serve(c *gin.Context) {
	conn, err := h.up.Upgrade(c.Writer, c.Request, nil)
	if err != nil {
		return
	}
	cl := &client{conn: conn, send: make(chan *websocket.PreparedMessage, 64)}
	go cl.writer()
	defer func() {
		h.mu.Lock()
		delete(h.clients, cl)
		h.mu.Unlock()
		close(cl.send)
	}()
	conn.SetReadLimit(4096)
	for {
		_, msg, err := conn.ReadMessage()
		if err != nil {
			return
		}
		var f frame
		if json.Unmarshal(msg, &f) != nil {
			continue
		}
		var topic string
		if json.Unmarshal(f.Data, &topic) != nil || topic != "bench" {
			continue
		}
		h.mu.Lock()
		switch f.Event {
		case "subscribe":
			h.clients[cl] = struct{}{}
		case "unsubscribe":
			delete(h.clients, cl)
		}
		h.mu.Unlock()
	}
}

func (cl *client) writer() {
	defer cl.conn.Close()
	for pm := range cl.send {
		cl.conn.SetWriteDeadline(time.Now().Add(10 * time.Second))
		if cl.conn.WritePreparedMessage(pm) != nil {
			return
		}
	}
}
