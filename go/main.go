package main

import (
	"errors"
	"log"
	"math/rand/v2"
	"net/http"
	"os"
	"runtime"
	"strconv"
	"strings"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/golang-jwt/jwt/v5"
	"gorm.io/driver/postgres"
	"gorm.io/gorm"
	"gorm.io/gorm/clause"
	"gorm.io/gorm/logger"
)

type Store struct {
	ID   int64  `json:"id"`
	Name string `json:"name"`
	City string `json:"city"`
}

type Part struct {
	ID         int64     `json:"id"`
	StoreID    int64     `json:"store_id"`
	Name       string    `json:"name"`
	SKU        string    `gorm:"column:sku" json:"sku"`
	Brand      string    `json:"brand"`
	PriceCents int       `json:"price_cents"`
	Currency   string    `json:"currency"`
	Stock      int       `json:"stock"`
	UpdatedAt  time.Time `json:"-"`
	Store      *Store    `json:"store,omitempty"`
}

type Order struct {
	ID         int64  `json:"id"`
	UserID     int64  `json:"user_id"`
	PartID     int64  `json:"part_id"`
	Quantity   int    `json:"quantity"`
	TotalCents int    `json:"total_cents"`
	Currency   string `json:"currency"`
	Status     string `json:"status"`
	Part       *Part  `json:"-"`
}

type orderInput struct {
	PartID   int64 `json:"part_id" binding:"required,gt=0"`
	Quantity int   `json:"quantity" binding:"required,min=1,max=10"`
}

type broadcastInput struct {
	T *float64 `json:"t" binding:"required"`
}

var errInsufficient = errors.New("insufficient_stock")

func main() {
	gin.SetMode(gin.ReleaseMode)
	pool, _ := strconv.Atoi(os.Getenv("POOL_SIZE"))
	if pool <= 0 {
		pool = 10
	}
	db, err := gorm.Open(postgres.Open(os.Getenv("DATABASE_URL")), &gorm.Config{
		SkipDefaultTransaction: true,
		Logger:                 logger.Default.LogMode(logger.Error),
	})
	if err != nil {
		log.Fatal(err)
	}
	sqlDB, _ := db.DB()
	sqlDB.SetMaxOpenConns(pool)
	sqlDB.SetMaxIdleConns(pool)
	log.Printf("GOMAXPROCS=%d pool=%d", runtime.GOMAXPROCS(0), pool)

	hub := newHub()
	r := gin.New()
	r.Use(gin.Recovery())

	r.GET("/health", func(c *gin.Context) { c.JSON(http.StatusOK, gin.H{"status": "ok"}) })

	r.GET("/parts/:id", func(c *gin.Context) {
		id, err := strconv.ParseInt(c.Param("id"), 10, 64)
		var p Part
		if err != nil || db.First(&p, id).Error != nil {
			c.JSON(http.StatusNotFound, gin.H{"error": "not_found"})
			return
		}
		c.JSON(http.StatusOK, p)
	})

	r.GET("/parts", func(c *gin.Context) {
		page, err := strconv.Atoi(c.DefaultQuery("page", "1"))
		if err != nil || page < 1 {
			page = 1
		}
		parts := []Part{}
		if err := db.Joins("Store").Where("parts.brand = ?", c.Query("brand")).
			Order("parts.id DESC").Limit(20).Offset((page - 1) * 20).Find(&parts).Error; err != nil {
			c.AbortWithStatus(http.StatusInternalServerError)
			return
		}
		c.JSON(http.StatusOK, gin.H{"page": page, "data": parts})
	})

	r.GET("/queries", func(c *gin.Context) {
		n, err := strconv.Atoi(c.Query("n"))
		if err != nil || n < 1 {
			n = 1
		} else if n > 50 {
			n = 50
		}
		out := make([]Part, n)
		for i := range out { // sequential, one query each
			if err := db.First(&out[i], rand.IntN(100000)+1).Error; err != nil {
				c.AbortWithStatus(http.StatusInternalServerError)
				return
			}
		}
		c.JSON(http.StatusOK, out)
	})

	auth := r.Group("/", jwtAuth([]byte(os.Getenv("JWT_SECRET"))))

	auth.POST("/orders", func(c *gin.Context) {
		var in orderInput
		if err := c.ShouldBindJSON(&in); err != nil {
			c.JSON(http.StatusUnprocessableEntity, gin.H{"error": "invalid", "detail": err.Error()})
			return
		}
		order := Order{UserID: c.GetInt64("user_id"), PartID: in.PartID, Quantity: in.Quantity, Status: "placed"}
		err := db.Transaction(func(tx *gorm.DB) error {
			var p Part
			if err := tx.Clauses(clause.Locking{Strength: "UPDATE"}).First(&p, in.PartID).Error; err != nil {
				return err
			}
			if p.Stock < in.Quantity {
				return errInsufficient
			}
			if err := tx.Model(&p).Update("stock", p.Stock-in.Quantity).Error; err != nil {
				return err
			}
			order.TotalCents = p.PriceCents * in.Quantity
			order.Currency = p.Currency
			return tx.Create(&order).Error
		})
		switch {
		case err == nil:
			c.JSON(http.StatusCreated, order)
		case errors.Is(err, gorm.ErrRecordNotFound):
			c.JSON(http.StatusNotFound, gin.H{"error": "not_found"})
		case errors.Is(err, errInsufficient):
			c.JSON(http.StatusConflict, gin.H{"error": "insufficient_stock"})
		default:
			c.AbortWithStatus(http.StatusInternalServerError)
		}
	})

	auth.GET("/me/orders", func(c *gin.Context) {
		var orders []Order
		if err := db.Joins("Part").Where("orders.user_id = ?", c.GetInt64("user_id")).
			Order("orders.id DESC").Limit(20).Find(&orders).Error; err != nil {
			c.AbortWithStatus(http.StatusInternalServerError)
			return
		}
		data := make([]gin.H, len(orders))
		for i, o := range orders {
			data[i] = gin.H{"id": o.ID, "part_id": o.PartID, "part_name": o.Part.Name, "quantity": o.Quantity,
				"total_cents": o.TotalCents, "currency": o.Currency, "status": o.Status}
		}
		c.JSON(http.StatusOK, gin.H{"data": data})
	})

	r.POST("/broadcast", func(c *gin.Context) {
		var in broadcastInput
		if err := c.ShouldBindJSON(&in); err != nil {
			c.JSON(http.StatusUnprocessableEntity, gin.H{"error": "invalid"})
			return
		}
		hub.publish(*in.T)
		c.JSON(http.StatusAccepted, gin.H{"status": "accepted"})
	})

	r.GET("/ws", hub.serve)

	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	log.Fatal(r.Run(":" + port))
}

func jwtAuth(secret []byte) gin.HandlerFunc {
	return func(c *gin.Context) {
		raw, ok := strings.CutPrefix(c.GetHeader("Authorization"), "Bearer ")
		var uid int64
		if ok {
			claims := jwt.MapClaims{}
			tok, err := jwt.ParseWithClaims(raw, claims, func(*jwt.Token) (any, error) { return secret, nil },
				jwt.WithValidMethods([]string{"HS256"}))
			if err == nil && tok.Valid {
				switch s := claims["sub"].(type) {
				case string:
					uid, _ = strconv.ParseInt(s, 10, 64)
				case float64:
					uid = int64(s)
				}
			}
		}
		if uid <= 0 {
			c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
			return
		}
		c.Set("user_id", uid)
		c.Next()
	}
}
