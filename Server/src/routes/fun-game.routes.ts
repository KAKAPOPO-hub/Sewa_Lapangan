import { Router } from "express";
import funGameController from "../controller/fun-game.controller";

const funGameRoutes = Router();

funGameRoutes.get("/", funGameController.getAll);

export default funGameRoutes;
