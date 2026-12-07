import type { Request, Response } from "express";
import { asc, eq } from "drizzle-orm";
import { db } from "../config/db";
import { funGamesTable, venuesTable } from "../config/schema";
import { sendApiError } from "../utils/api-error";

export class FunGameController {
  constructor(private readonly database = db) {}

  getAll = async (_req: Request, res: Response) => {
    try {
      const games = await this.database
        .select({
          id: funGamesTable.id,
          communityId: funGamesTable.communityId,
          venueId: funGamesTable.venueId,
          title: funGamesTable.title,
          category: funGamesTable.category,
          playDate: funGamesTable.playDate,
          startHour: funGamesTable.startHour,
          maxPlayers: funGamesTable.maxPlayers,
          feePerPerson: funGamesTable.feePerPerson,
          venueName: venuesTable.name,
          venueAddress: venuesTable.address,
        })
        .from(funGamesTable)
        .leftJoin(venuesTable, eq(funGamesTable.venueId, venuesTable.id))
        .orderBy(asc(funGamesTable.playDate), asc(funGamesTable.startHour));

      return res.status(200).json({
        success: true,
        message: "Fun games fetched successfully",
        data: { games },
      });
    } catch (error) {
      return sendApiError(res, error, "Failed to fetch fun games");
    }
  };
}

export default new FunGameController();
