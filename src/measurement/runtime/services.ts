import { sessionStager } from "../staging/index.js";
import { createSubjectClient } from "../subjects/index.js";

export function createRuntimeServices() {
  return { clients: createSubjectClient, stager: sessionStager };
}
