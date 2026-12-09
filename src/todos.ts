export type Todo = { id: string; title: string; createdAt: number };

export const STORAGE_KEY = "this-is-todo-app:todos:v1";

type StorageLike = Pick<Storage, "getItem" | "setItem">;

/** 空・空白だけのタイトルは null を返す（追加しない）。 */
export function normalizeTitle(raw: string): string | null {
  const title = raw.trim();
  return title === "" ? null : title;
}

export function loadTodos(storage: StorageLike): Todo[] {
  const raw = storage.getItem(STORAGE_KEY);
  if (raw === null) return [];
  try {
    const parsed: unknown = JSON.parse(raw);
    return Array.isArray(parsed) ? parsed.filter(isTodo) : [];
  } catch {
    return [];
  }
}

export function saveTodos(storage: StorageLike, todos: Todo[]): void {
  storage.setItem(STORAGE_KEY, JSON.stringify(todos));
}

/** 末尾に追加する（一覧は追加順）。タイトルが空なら元の配列をそのまま返す。 */
export function addTodo(todos: Todo[], rawTitle: string, now: number, id: string): Todo[] {
  const title = normalizeTitle(rawTitle);
  if (title === null) return todos;
  return [...todos, { id, title, createdAt: now }];
}

function isTodo(value: unknown): value is Todo {
  if (typeof value !== "object" || value === null) return false;
  const v = value as Record<string, unknown>;
  return typeof v.id === "string" && typeof v.title === "string" && typeof v.createdAt === "number";
}
