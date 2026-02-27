import Detonator, { Platform } from "detonator";

export interface LocationData {
  latitude: number;
  longitude: number;
  altitude: number | null;
  accuracy: number | null;
  speed: number | null;
  time: number;
  bearing: number | null;
  provider: string | null;
  verticalAccuracy: number | null;
  course: number | null;
}

export class Location {
  public static async requestPermission(
    options: Partial<{
      background: boolean;
    }> = {},
  ): Promise<boolean> {
    const tmpOptions = { ...options };

    tmpOptions.background = options.background ?? false;

    return await Detonator.request(
      "com.iconshot.detonator.location::requestPermission",
      tmpOptions,
    ).fetchAndDecode();
  }

  public static async getLocation(
    options: Partial<{
      accurate: boolean;
      maxAge: number;
      maxAccuracy: number;
      timeout: number;
    }> = {},
  ): Promise<LocationData> {
    const tmpOptions = { ...options };

    tmpOptions.accurate = options.accurate ?? false;

    if (Platform.get() === "ios") {
      tmpOptions.accurate = true;
    }

    tmpOptions.maxAge = options.maxAge ?? 15000;

    tmpOptions.maxAccuracy =
      options.maxAccuracy ?? (tmpOptions.accurate ? 60 : 200);

    tmpOptions.timeout =
      options.timeout ?? (tmpOptions.accurate ? 20000 : 10000);

    return await Detonator.request(
      "com.iconshot.detonator.location::getLocation",
      tmpOptions,
    ).fetchAndDecode();
  }
}
