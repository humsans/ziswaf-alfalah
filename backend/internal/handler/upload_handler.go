package handler

import (
	"bytes"
	"errors"
	"io"
	"net/http"
	"os"
	"path/filepath"

	"github.com/google/uuid"
)

const (
	maxBuktiBayarSize = 10 << 20 // 10 MB
	multipartOverhead = 1 << 20  // 1 MB batas overhead header multipart
)

var allowedImageMIME = map[string]string{
	"image/jpeg": ".jpg",
	"image/png":  ".png",
	"image/webp": ".webp",
}

type UploadHandler struct {
	uploadDir string
}

func NewUploadHandler(uploadDir string) *UploadHandler {
	return &UploadHandler{uploadDir: uploadDir}
}

type uploadResponse struct {
	URL            string `json:"url"`
	BuktiBayarPath string `json:"bukti_bayar_path"`
	MimeType       string `json:"mime_type"`
	Size           int64  `json:"size"`
}

func (h *UploadHandler) UploadBukti(w http.ResponseWriter, r *http.Request) {
	r.Body = http.MaxBytesReader(w, r.Body, maxBuktiBayarSize+multipartOverhead)

	if err := r.ParseMultipartForm(maxBuktiBayarSize); err != nil {
		var maxBytesErr *http.MaxBytesError
		if errors.As(err, &maxBytesErr) {
			writeError(w, http.StatusRequestEntityTooLarge, "ukuran file melebihi batas maksimal 10 MB")
			return
		}
		writeError(w, http.StatusBadRequest, "request multipart tidak valid")
		return
	}
	if r.MultipartForm != nil {
		defer func() { _ = r.MultipartForm.RemoveAll() }()
	}

	file, header, err := r.FormFile("file")
	if err != nil {
		file, header, err = r.FormFile("bukti_bayar")
		if err != nil {
			writeError(w, http.StatusBadRequest, "file gambar bukti bayar wajib diunggah pada field 'file'")
			return
		}
	}
	defer func() { _ = file.Close() }()

	if header != nil && header.Size > maxBuktiBayarSize {
		writeError(w, http.StatusRequestEntityTooLarge, "ukuran file melebihi batas maksimal 10 MB")
		return
	}

	// Baca maksimal 512 byte pertama untuk mendeteksi MIME type dari magic bytes.
	sniffBuf := make([]byte, 512)
	n, err := io.ReadFull(file, sniffBuf)
	if err != nil && !errors.Is(err, io.EOF) && !errors.Is(err, io.ErrUnexpectedEOF) {
		writeError(w, http.StatusBadRequest, "gagal membaca isi file")
		return
	}
	if n == 0 {
		writeError(w, http.StatusBadRequest, "file tidak boleh kosong")
		return
	}
	sniffBuf = sniffBuf[:n]

	mimeType := http.DetectContentType(sniffBuf)
	ext, ok := allowedImageMIME[mimeType]
	if !ok {
		writeError(w, http.StatusBadRequest, "format file harus berupa gambar JPG, PNG, atau WebP")
		return
	}

	if err := os.MkdirAll(h.uploadDir, 0o755); err != nil {
		writeError(w, http.StatusInternalServerError, "gagal menyiapkan direktori unggahan")
		return
	}

	fileName := uuid.NewString() + ext
	destPath := filepath.Join(h.uploadDir, fileName)

	dst, err := os.OpenFile(destPath, os.O_CREATE|os.O_WRONLY|os.O_EXCL, 0o644)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "gagal menyimpan file bukti bayar")
		return
	}

	combinedReader := io.MultiReader(bytes.NewReader(sniffBuf), file)
	written, copyErr := io.Copy(dst, io.LimitReader(combinedReader, maxBuktiBayarSize+1))
	closeErr := dst.Close()

	if copyErr != nil || closeErr != nil {
		_ = os.Remove(destPath)
		writeError(w, http.StatusInternalServerError, "gagal menulis file bukti bayar")
		return
	}

	if written > maxBuktiBayarSize {
		_ = os.Remove(destPath)
		writeError(w, http.StatusRequestEntityTooLarge, "ukuran file melebihi batas maksimal 10 MB")
		return
	}

	relURL := "/uploads/" + fileName
	writeJSON(w, http.StatusCreated, uploadResponse{
		URL:            relURL,
		BuktiBayarPath: relURL,
		MimeType:       mimeType,
		Size:           written,
	})
}
