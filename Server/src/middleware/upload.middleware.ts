import multer from "multer";
import type { RequestHandler } from "express";

const imageUpload = multer({
  storage: multer.memoryStorage(),
  limits: {
    fileSize: 5 * 1024 * 1024,
    files: 1,
  },
  fileFilter: (_req, file, callback) => {
    if (!file.mimetype.startsWith("image/")) {
      callback(new Error("Only image files are allowed"));
      return;
    }

    callback(null, true);
  },
}).single("image");

export const uploadSingleImage: RequestHandler = (req, res, next) => {
  imageUpload(req, res, (error) => {
    if (error instanceof multer.MulterError) {
      const status = error.code === "LIMIT_FILE_SIZE" ? 413 : 400;
      return res.status(status).json({
        success: false,
        message: error.message,
        data: null,
      });
    }

    if (error) {
      console.error("Venue image upload rejected:", error);
      return res.status(400).json({
        success: false,
        message: error.message,
        data: null,
      });
    }

    return next();
  });
};
