package handler

import (
	"bytes"
	"encoding/json"
	"mime/multipart"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestUploadHandler_UploadBukti(t *testing.T) {
	// Minimal valid headers for MIME detection via http.DetectContentType
	pngBytes := []byte{0x89, 'P', 'N', 'G', 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D}
	jpgBytes := []byte{0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 'J', 'F', 'I', 'F', 0x00, 0x01}
	webpBytes := []byte{'R', 'I', 'F', 'F', 0x24, 0x00, 0x00, 0x00, 'W', 'E', 'B', 'P', 'V', 'P', '8', ' '}

	tests := []struct {
		name       string
		fieldName  string
		fileName   string
		content    []byte
		wantStatus int
		wantExt    string
	}{
		{
			name:       "upload PNG valid",
			fieldName:  "file",
			fileName:   "bukti.png",
			content:    pngBytes,
			wantStatus: http.StatusCreated,
			wantExt:    ".png",
		},
		{
			name:       "upload JPG valid",
			fieldName:  "file",
			fileName:   "bukti.jpg",
			content:    jpgBytes,
			wantStatus: http.StatusCreated,
			wantExt:    ".jpg",
		},
		{
			name:       "upload WebP valid lewat field bukti_bayar",
			fieldName:  "bukti_bayar",
			fileName:   "bukti.webp",
			content:    webpBytes,
			wantStatus: http.StatusCreated,
			wantExt:    ".webp",
		},
		{
			name:       "tolak file bukan gambar (text/plain)",
			fieldName:  "file",
			fileName:   "fake.jpg",
			content:    []byte("ini bukan file gambar"),
			wantStatus: http.StatusBadRequest,
		},
	}

	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			uploadDir := t.TempDir()
			h := NewUploadHandler(uploadDir)

			var body bytes.Buffer
			writer := multipart.NewWriter(&body)
			part, err := writer.CreateFormFile(tc.fieldName, tc.fileName)
			if err != nil {
				t.Fatalf("create form file: %v", err)
			}
			if _, err := part.Write(tc.content); err != nil {
				t.Fatalf("write part: %v", err)
			}
			if err := writer.Close(); err != nil {
				t.Fatalf("close writer: %v", err)
			}

			req := httptest.NewRequest(http.MethodPost, "/api/uploads/bukti-bayar", &body)
			req.Header.Set("Content-Type", writer.FormDataContentType())
			rr := httptest.NewRecorder()

			h.UploadBukti(rr, req)

			if rr.Code != tc.wantStatus {
				t.Fatalf("status = %d, ingin %d (body=%s)", rr.Code, tc.wantStatus, rr.Body.String())
			}

			if tc.wantStatus == http.StatusCreated {
				var resp uploadResponse
				if err := json.Unmarshal(rr.Body.Bytes(), &resp); err != nil {
					t.Fatalf("unmarshal response: %v", err)
				}
				if !strings.HasPrefix(resp.URL, "/uploads/") || !strings.HasSuffix(resp.URL, tc.wantExt) {
					t.Fatalf("url tidak sesuai: %s", resp.URL)
				}
				savedPath := filepath.Join(uploadDir, strings.TrimPrefix(resp.URL, "/uploads/"))
				if _, err := os.Stat(savedPath); err != nil {
					t.Fatalf("file hasil upload tidak ditemukan di %s: %v", savedPath, err)
				}
			}
		})
	}
}
