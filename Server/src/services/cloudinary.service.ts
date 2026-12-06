import cloudinary from "../config/cloudinary";

export const getCloudinaryPublicId = (imageUrl: string): string | undefined => {
  try {
    const url = new URL(imageUrl);
    if (url.hostname !== "res.cloudinary.com") {
      return undefined;
    }

    const pathSegments = url.pathname.split("/").filter(Boolean);
    const uploadIndex = pathSegments.findIndex(
      (segment, index) =>
        segment === "upload" && pathSegments[index - 1] === "image",
    );
    if (uploadIndex < 0) {
      return undefined;
    }

    const versionIndex = pathSegments.findIndex(
      (segment, index) => index > uploadIndex && /^v\d+$/.test(segment),
    );
    if (versionIndex < 0 || versionIndex === pathSegments.length - 1) {
      return undefined;
    }

    const assetPath = decodeURIComponent(
      pathSegments.slice(versionIndex + 1).join("/"),
    );
    const publicId = assetPath.replace(/\.[^/.]+$/, "");
    return publicId || undefined;
  } catch {
    return undefined;
  }
};

export const uploadToCloudinary = (
  fileBuffer: Buffer,
  folder = "lapangan/venues",
): Promise<{ secure_url: string; public_id: string }> =>
  new Promise((resolve, reject) => {
    cloudinary.uploader
      .upload_stream({ folder, resource_type: "image" }, (error, result) => {
        if (error) {
          reject(error);
          return;
        }

        if (!result) {
          reject(new Error("Cloudinary upload returned no result"));
          return;
        }

        resolve({
          secure_url: result.secure_url,
          public_id: result.public_id,
        });
      })
      .end(fileBuffer);
  });

export const deleteFromCloudinary = async (publicId: string): Promise<void> => {
  const result = await cloudinary.uploader.destroy(publicId);

  if (result.result !== "ok" && result.result !== "not found") {
    throw new Error(`Cloudinary failed to delete image: ${result.result}`);
  }
};
